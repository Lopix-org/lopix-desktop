"""Plan and resume one product release without ever replacing an asset."""

import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time

from github import GitHub, check, digest, encode, output, report, verify_digest


DESKTOP = Path(__file__).resolve().parents[2]
MANIFEST = "release-manifest.json"
PRODUCTS = ("server", "composite", "desktop", "keyring", "apps", "libs", "celest")


def repository(product):
    check(product in PRODUCTS, f"unknown product {product}")
    return "Lopix-org/lopix-" + ("web" if product == "celest" else product)


def validate_version(version):
    check(re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+(?:-(?:alpha|beta|rc)\.[1-9][0-9]*)?", version),
          "expected a numbered release version")


def git(repo, *args):
    return subprocess.check_output(["git", "-c", f"safe.directory={repo.resolve()}", "-C", repo, *args],
                                   text=True).strip()


def packaging_sha():
    sha = os.environ["PACKAGING_SHA"]
    check(re.fullmatch("[a-f0-9]{40}", sha) and git(DESKTOP, "rev-parse", "HEAD") == sha,
          "Desktop must be checked out at the exact reusable workflow commit")
    check(not git(DESKTOP, "status", "--porcelain", "--", "packaging", ".github/workflows/release.yml"),
          "modified packaging or workflow in Desktop checkout")
    return sha


def target_names(manifest):
    return [entry["target"] for entry in manifest["inputs"]["targets"]]


def index_name(product, target):
    return f"lopix-{product}-{target}.json"


def receipt_name(target):
    return f"SHA256-{target}.json"


def check_name(name):
    check(re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9._-]*", name), f"invalid asset name {name!r}")


def asset_name(target, package):
    # This is the same escaping as packaging/sign.sh.
    return target + "-" + package.replace("~", "_tilde_").replace("+", "_plus_")


def check_packages(target, record):
    # rpmsign changes the package itself. Arch and Debian keep the original
    # package bytes, and Arch also has detached signature assets.
    files = record["files"]
    check(record["built"], f"missing build record for {target}")
    for package, original in record["built"].items():
        name = asset_name(target, package)
        check(name in files and (package.endswith(".rpm") or original == files[name]),
              f"signed files disagree with the native build for {name}")


def signed_assets(manifest, target, data):
    inputs = manifest["inputs"]
    product = inputs["product"]
    envelope = json.loads(data)
    index = envelope["index"]
    check(envelope["signature"] and index["repo"] == repository(product) and index["product"] == product
          and index["tag"] == "v" + inputs["version"] and index["target"] == target,
          f"wrong signed index for {target}")
    files = {}
    for package, meta in index["assets"].items():
        name = asset_name(target, package)
        check_name(name)
        check(package.startswith("lopix") and name not in files and re.fullmatch("[0-9a-f]{64}", meta["sha256"]),
              f"bad package in {target} index")
        files[name] = meta["sha256"]
    check(files, f"empty index for {target}")
    files[index_name(product, target)] = digest(data)
    return files


def native_hashes(directory, target, manifest_sha):
    check((directory / "BUILD").read_text().split() == [manifest_sha, target],
          f"wrong build inputs for {target}")
    files = {p.name: digest(p) for p in directory.glob("lopix*")}
    lines = (directory / "SHA256SUMS").read_text().splitlines()
    recorded = {name: sha for sha, name in (line.split() for line in lines)}
    check(files and recorded == files, f"native artifact digest conflict for {target}")
    return files


class Publication:
    def __init__(self, api, product, version, sha=None):
        self.api = api
        self.product, self.version = product, version
        self.release, self.assets = api.lookup("v" + version)
        self.manifest = None
        self.receipts = {}
        self.missing = {}
        self.sources = set()
        if self.release:
            if sha:
                check(self.release["target_commitish"] == sha, "release belongs to another commit")
            if MANIFEST in self.assets:
                body = api.read(self.assets[MANIFEST])
                manifest = json.loads(body)
                check(encode(manifest) == body, "unexpected manifest encoding")
                self.bind(manifest)
            else:
                check(self.release["draft"] and not self.assets, "existing release has no input manifest")

    def bind(self, manifest):
        inputs = manifest["inputs"]
        check(inputs["product"] == self.product and inputs["version"] == self.version,
              "wrong product or version in release manifest")
        check(self.manifest is None or self.manifest == manifest, "release manifest conflict")
        if self.release:
            check(self.release["target_commitish"] == inputs["source_sha"], "release commit conflict")
        self.manifest = manifest
        self.sha = digest(encode(manifest))
        for name, expected in manifest["sources"].items():
            check_name(name)
            if name in self.assets:
                verify_digest(self.assets[name], expected)
            else:
                self.sources.add(name)
        for target in target_names(manifest):
            check_name(target)
            receipt = receipt_name(target)
            index = index_name(self.product, target)
            if receipt not in self.assets:
                check(index not in self.assets and not any(n.startswith(target + "-lopix") for n in self.assets),
                      f"{target} has packages or an index without a receipt")
                continue
            record = json.loads(self.api.read(self.assets[receipt]))
            check(record["manifest_sha256"] == self.sha, f"manifest conflict for {target}")
            check_packages(target, record)
            files = record["files"]
            check(index in files and len(files) > 1, f"incomplete {target} receipt")
            absent = []
            for name, expected in files.items():
                check_name(name)
                check(name == index or name.startswith(target + "-lopix"), f"unexpected asset {name}")
                if name in self.assets:
                    verify_digest(self.assets[name], expected)
                else:
                    absent.append(name)
            if index in self.assets:
                check(files == signed_assets(manifest, target, self.api.read(self.assets[index])),
                      f"index disagrees with {receipt}")
            self.receipts[target] = record
            if absent:
                self.missing[target] = absent

    def plan(self, work, packages):
        packages.mkdir()
        for target in target_names(self.manifest):
            source = work / f"packages-{target}"
            if source.exists():
                built = native_hashes(source, target, self.sha)
                if target in self.receipts:
                    check(built == self.receipts[target]["built"], f"conflicting native build for {target}")
                else:
                    shutil.move(source, packages / target)
        return any(packages.iterdir())

    def publish(self, source, packages, signed, artifact_id):
        # Preflight all hashes before the first write. Interrupted signatures
        # (notably RPM, and Arch .sig files) cannot be reproduced by signing again.
        uploads = {}
        restores = {}
        for name in sorted(self.sources):
            check(digest(source / name) == self.manifest["sources"][name], f"source conflict for {name}")
            uploads[name] = source / name
        for target, names in self.missing.items():
            restores.setdefault(self.receipts[target]["artifact_id"], []).extend(names)
        for artifact, names in restores.items():
            signed.mkdir(exist_ok=True)
            self.api.restore(artifact, names, signed)
        records, indexes = {}, {}
        for target in target_names(self.manifest):
            index = index_name(self.product, target)
            if target in self.receipts:
                files = self.receipts[target]["files"]
                pending = self.missing.get(target, [])
                if index in pending:
                    check(signed_assets(self.manifest, target, (signed / index).read_bytes()) == files,
                          f"restored index disagrees with receipt for {target}")
            elif (packages / target).is_dir():
                check(artifact_id > 0, "signed packages must be staged before publication")
                files = signed_assets(self.manifest, target, (signed / index).read_bytes())
                self.receipts[target] = {
                    "manifest_sha256": self.sha, "artifact_id": artifact_id, "files": files,
                    "built": native_hashes(packages / target, target, self.sha),
                }
                check_packages(target, self.receipts[target])
                records[receipt_name(target)] = encode(self.receipts[target])
                pending = files
            else:
                continue
            for name in pending:
                check(digest(signed / name) == files[name], f"signed asset conflict for {name}")
                (indexes if name == index else uploads)[name] = signed / name
        check(self.receipts, "no successful builds or previous targets for this version")
        started = time.monotonic()
        if self.release is None:
            self.release = self.api.create(self.product, self.version, self.manifest["inputs"]["source_sha"],
                                           (source / "notes.md").read_text())
        if MANIFEST not in self.assets:
            self.api.upload(self.release, MANIFEST, encode(self.manifest))
        # Each receipt goes before its first package. All indexes go last.
        for name, data in [*records.items(), *uploads.items(), *indexes.items()]:
            self.api.upload(self.release, name, data)
        if self.release["draft"]:
            self.api.finish(self.release)
        report(f"Published or verified {self.product} {self.version} for " + ", ".join(sorted(self.receipts)) +
               f". Uploaded {self.api.uploaded} bytes in {time.monotonic() - started:.1f} s. "
               f"Downloaded {self.api.downloaded} bytes.")


def main(command):
    start = time.monotonic()
    work, packages = Path("work"), Path("packages")
    source = work / "release"
    product, version = os.environ["PRODUCT"], os.environ["VERSION"]
    repo, sha = os.environ["GITHUB_REPOSITORY"], os.environ["GITHUB_SHA"]
    validate_version(version)
    check(repo == repository(product), "only the product repository can publish")
    manifest = json.loads((source / MANIFEST).read_bytes())
    inputs = manifest["inputs"]
    check(digest(encode(manifest)) == os.environ["MANIFEST_SHA"] and inputs["source_sha"] == sha,
          "unexpected source manifest or trigger SHA")
    check(inputs["packaging_sha"] == inputs["workflow_sha"] == inputs["signing_sha"] == packaging_sha()
          and inputs["signing_sha256"] == digest(DESKTOP / "packaging/sign.sh"),
          "signing checkout disagrees with the frozen packaging snapshot")
    live = Publication(GitHub(repo), product, version, sha)
    if live.manifest is None:
        live.bind(manifest)
    else:
        check(live.manifest == manifest, "release manifest conflict")
    if command == "plan":
        output("sign", live.plan(work, packages))
    elif command == "publish":
        live.publish(source, packages, Path("signed"), int(os.environ.get("ARTIFACT_ID") or 0))
        report(f"Publication took {time.monotonic() - start:.1f} s.")
    else:
        raise ValueError("expected plan or publish")


if __name__ == "__main__":
    main(sys.argv[1])
