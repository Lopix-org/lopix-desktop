"""Read-only discovery check. Can be run without any build or signing artifacts."""

from datetime import datetime, timezone
import json
import os
import sys
import time
import urllib.request

from github import GitHub, check, report
from publish import Publication, repository, target_names, validate_version


def offered():
    with urllib.request.urlopen("https://lopix.org/repo/", timeout=15) as response:
        return json.load(response)["targets"]


def verify(live, fetch=offered, attempts=45, interval=20):
    check(live.manifest is not None, "no release manifest for this version")
    check(not live.sources, f"missing source files: {sorted(live.sources)}")
    start = time.monotonic()
    targets = target_names(live.manifest)
    published = set() if live.release["draft"] else set(live.receipts) - set(live.missing)
    versions = {}
    waiting = set(published)
    for attempt in range(attempts):
        try:
            site = fetch()
            versions = {t: site.get(t, {}).get("products", {}).get(live.product) for t in targets}
            waiting = {t for t in published if versions[t] != "v" + live.version}
        except (OSError, ValueError, KeyError, AttributeError) as error:
            print(f"Discovery lookup failed: {error}", file=sys.stderr)
        if not waiting:
            break
        if attempt + 1 < attempts:
            time.sleep(interval)
    lines = [f"### {live.product} {live.version}", "", "| Target | Built | Signed | Published | Offered |",
             "|---|---|---|---|---|"]
    for target in targets:
        built = "yes" if live.receipts.get(target, {}).get("built") else "no"
        signed = "yes" if target in live.receipts else "no"
        status = "yes" if target in published else "no"
        version = versions.get(target) or ("none" if versions else "unknown")
        lines.append(f"| {target} | {built} | {signed} | {status} | {version} |")
    lines.append(f"\nDiscovery took {time.monotonic() - start:.1f} s across {attempt + 1} checks.")
    report("\n".join(lines))
    check(published and not live.missing and not live.release["draft"], "publication is incomplete")
    check(not waiting, f"lopix.org has not offered {live.product} {live.version} for {', '.join(sorted(waiting))}. "
                       "Check lopix-sync and retry only verification.")


def metrics():
    # A snapshot, through this step. Archive sizes are the compressed bytes
    # GitHub stores, not a guess at HTTP overhead or the billable job time.
    api = GitHub(os.environ["GITHUB_REPOSITORY"])
    run = f"actions/runs/{os.environ['GITHUB_RUN_ID']}"
    jobs = api.pages(f"{run}/attempts/{os.environ['GITHUB_RUN_ATTEMPT']}/jobs", "jobs")
    now = datetime.now(timezone.utc)
    total = 0
    lines = ["### This attempt so far", "", "| Job | Queue seconds | Runner seconds |", "|---|---:|---:|"]
    for job in jobs:
        if not job["started_at"] or job["conclusion"] == "skipped":
            continue
        start = datetime.fromisoformat(job["started_at"])
        end = datetime.fromisoformat(job["completed_at"]) if job["completed_at"] else now
        wait = int((start - datetime.fromisoformat(job["created_at"])).total_seconds()) if job.get("created_at") else "—"
        seconds = int((end - start).total_seconds())
        total += seconds
        lines.append(f"| {job['name']} | {wait} | {seconds} |")
    lines.extend([f"\nRunner minutes so far: {total/60:.2f}.", "", "Compressed artifacts for this run (bytes)"])
    for item in api.pages(f"{run}/artifacts", "artifacts"):
        lines.append(f"- {item['name']} — {item['size_in_bytes']}")
    report("\n".join(lines))


if __name__ == "__main__":
    if sys.argv[1:] == ["metrics"]:
        metrics()
    else:
        product, version = os.environ["PRODUCT"], os.environ["VERSION"]
        validate_version(version)
        live = Publication(GitHub(repository(product)), product, version)
        if os.environ.get("MANIFEST_SHA"):
            check(live.manifest and live.sha == os.environ["MANIFEST_SHA"], "publication manifest mismatch")
        verify(live)
