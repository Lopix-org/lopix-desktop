"""Freeze selective source inputs once, then bind the exported recipes to them."""

import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

from github import GitHub, check, digest, encode, output, report
from publish import (DESKTOP, MANIFEST, PRODUCTS, Publication, git, packaging_sha,
                     repository, validate_version)


CACHE = Path("cache")
FROZEN = CACHE / "frozen" / "inputs.json"
RELEASE = CACHE / "release"
RECIPES = CACHE / "recipes"
COMPILER = {
    "address": "https://github.com/FicshScript/FicshScript/releases/download/v26.3.4.2/ficshscript-26.3.4.2-linux-x86_64.tar.gz",
    "sha256": "dcd53c9b41009482ac86cf4026a24b189c2373e19962dbdb4130c13b576f1653",
}


def checkout(name, sha=None, history=False):
    check(name in [repository(p).split("/")[1] for p in PRODUCTS], f"unknown repository {name}")
    if sha:
        check(re.fullmatch("[0-9a-f]{40}", sha), f"invalid revision for {name}")
    path = DESKTOP.parent / name
    if path != DESKTOP:
        path.mkdir()
        git(path, "init", "-q")
        git(path, "remote", "add", "origin", f"https://github.com/Lopix-org/{name}.git")
        options = ["--tags"] if history else ["--no-tags", "--depth=1"]
        git(path, "fetch", "--quiet", *options, "origin", sha or "refs/heads/main")
        git(path, "checkout", "--quiet", "--detach", "FETCH_HEAD")
    head = git(path, "rev-parse", "HEAD")
    check(not sha or sha == head, f"{name} was not checked out at {sha}")
    return head


def targets(product, previous):
    matrix = json.loads(subprocess.check_output(["sh", DESKTOP / "packaging/build.sh", "targets", product]))
    frozen = {entry["target"]: entry["image"] for entry in previous}
    for entry in matrix:
        name, tag = entry["image"].rsplit(":", 1)
        repo = "docker.io/" + (name if "/" in name else "library/" + name)
        if previous:
            image = frozen[entry["target"]]
        else:
            checksum = subprocess.check_output(["skopeo", "inspect", "--no-tags", "--format", "{{.Digest}}",
                                                f"docker://{repo}:{tag}"], text=True).strip()
            image = f"{repo}@{checksum}"
        check(re.fullmatch(re.escape(repo) + r"@sha256:[0-9a-f]{64}", image), f"invalid image digest for {repo}")
        entry["image"] = image
    check(not previous or previous == matrix, "release target list changed")
    return matrix


def inputs_for(product, version, commits, saved):
    names = subprocess.check_output(["sh", DESKTOP / "packaging/inputs.sh", product], text=True).split()
    check(set(commits) <= set(names), "selected repositories omit the product or packaging")
    pins = {}
    for name in names:
        if name == "lopix-libs" and product != "libs":
            continue
        if name not in commits:
            commits[name] = checkout(name, saved["commits"][name] if saved else None)
        if name == "lopix-desktop" and product not in ("desktop", "keyring"):
            continue
        lock = DESKTOP.parent / name / "dependencies.lock"
        if lock.exists():
            pin = re.search(r"^LOPIX_LIBS_REV\s*:=\s*([0-9a-f]{40})$", lock.read_text(), re.M)
            check(pin, f"invalid library pin in {name}/dependencies.lock")
            pins[name] = pin[1]
    if "lopix-libs" in names and product != "libs":
        check(len(set(pins.values())) == 1, "missing or inconsistent library pins")
        commits["lopix-libs"] = checkout("lopix-libs", next(iter(pins.values())))
    engine = None
    if product == "celest":
        lines = (DESKTOP.parent / "lopix-web/engine/pin.tsv").read_text().splitlines()
        fields = dict(line.split("\t", 1) for line in lines if line and not line.startswith("#"))
        engine = {k: fields[k] for k in ("address", "sha256", "version", "commit")}
        check(re.fullmatch(r"https://[^\s]+/ladybird-[a-zA-Z0-9._-]+\.zst", engine["address"])
              and re.fullmatch("[a-f0-9]{64}", engine["sha256"]), "bad engine pin")
    package = commits["lopix-desktop"]
    result = {
        "product": product, "version": version, "source_sha": commits[repository(product).split("/")[1]],
        "packaging_sha": package, "workflow_sha": package, "signing_sha": package,
        "signing_sha256": digest(DESKTOP / "packaging/sign.sh"), "commits": commits, "library_pins": pins,
        "targets": targets(product, saved["targets"] if saved else []), "compiler": COMPILER, "engine": engine,
    }
    check(not saved or saved == result, "frozen release inputs changed")
    return result


def notes(product, version, path, matrix):
    section = re.search(r"^## " + re.escape(version) + r"\n(.*?)(?=^## |\Z)",
                        (path / "CHANGELOG.md").read_text(), re.M | re.S)
    body = section[1].strip() if section else ""
    if body:
        body = re.sub(r"\]\(([^:)]+)\)", rf"](https://github.com/{repository(product)}/blob/v{version}/\1)", body)
    else:
        previous = subprocess.run(["git", "-C", path, "describe", "--tags", "--abbrev=0", "--match", "v*", "HEAD^"],
                                  text=True, capture_output=True).stdout.strip()
        lines = git(path, "log", "--no-merges", "--format=- %s", f"{previous}..HEAD" if previous else "HEAD")
        body = "\n".join([line for line in lines.splitlines() if line != f"- Lopix {version}"][:40])
    option = "" if product == "desktop" else f" -s -- {product}"
    ubuntu = "24.04 and 26.04" if any(t["target"] == "ubuntu2404" for t in matrix) else "26.04"
    return f"""{body}

## Install

```sh
curl -fsSL https://lopix.org/install.sh | sh{option}
```

For Arch Linux, CachyOS, Debian 13, Ubuntu {ubuntu}, Fedora 44 and 45, and OpenMandriva Rock and ROME. [Other ways to install](https://lopix.org/docs/).
"""


def freeze():
    product, publish = os.environ["PRODUCT"], os.environ["PUBLISH"] == "true"
    caller, trigger = os.environ["GITHUB_REPOSITORY"], os.environ["GITHUB_SHA"]
    repo = repository(product)
    check(caller == repo or (not publish and caller == repository("desktop")), "incorrect product for caller")
    packaging = packaging_sha()
    saved = json.loads(FROZEN.read_bytes()) if FROZEN.exists() else None
    name = repo.split("/")[1]
    path = DESKTOP.parent / name
    sha = checkout(name, trigger if repo == caller else saved and saved["source_sha"], history=True)
    if caller == repository("desktop"):
        check(packaging == trigger, "Desktop must run at the triggering SHA")
    else:
        uses = f"Lopix-org/lopix-desktop/.github/workflows/release.yml@{packaging}"
        check(re.search(r"^\s*uses:\s*" + re.escape(uses) + r"\s*$",
                        (path / ".github/workflows/release.yml").read_text(), re.M), "caller workflow pin mismatch")
    version = (path / "VERSION").read_text().strip()
    cached = (RELEASE / MANIFEST).exists()
    manifest = json.loads((RELEASE / MANIFEST).read_bytes()) if cached else None
    api = GitHub(caller)
    skip = set()
    need_sources = False
    if publish:
        validate_version(version)
        if git(path, "tag", "--list", f"v{version}"):
            check(git(path, "rev-parse", f"refs/tags/v{version}^{{commit}}") == trigger,
                  f"v{version} already points to another commit")
        live = Publication(api, product, version, trigger)
        if live.manifest:
            check(not cached or manifest == live.manifest, "cached and published manifests differ")
            manifest = live.manifest
            skip.update(live.receipts)
            need_sources = bool(live.sources)
    if manifest:
        check(not saved or saved == manifest["inputs"], "different frozen inputs for release")
        saved = manifest["inputs"]
    commits = {"lopix-desktop": packaging, name: sha}
    inputs = inputs_for(product, version, commits, saved)
    output("save_inputs", not FROZEN.exists())
    FROZEN.parent.mkdir(parents=True, exist_ok=True)
    FROZEN.write_bytes(encode(inputs))
    if cached and int(os.environ["GITHUB_RUN_ATTEMPT"]) > 1:
        artifacts = api.pages(f"actions/runs/{os.environ['GITHUB_RUN_ID']}/artifacts", "artifacts")
        skip.update(a["name"].removeprefix("packages-") for a in artifacts
                    if a["name"].startswith("packages-") and not a["expired"])
    matrix = [item for item in inputs["targets"] if item["target"] not in skip]
    RELEASE.mkdir(exist_ok=True)
    if manifest:
        (RELEASE / MANIFEST).write_bytes(encode(manifest))
    if not cached:
        (RELEASE / "notes.md").write_text(notes(product, version, path, inputs["targets"]))
    recipes = (RECIPES / "recipes.tar").exists()
    # Reuse artifacts on Re-run all jobs. Only an interrupted first export
    # or a new run adding previously failed targets needs to regenerate them.
    prepare = not manifest or (bool(matrix) and not recipes) or (not cached and (need_sources or bool(matrix)))
    output("prepare", prepare)
    output("save_release", not cached)
    output("save_recipes", bool(matrix) and not recipes)
    output("version", version)
    output("targets", matrix)
    output("signing_image", next(t["image"] for t in inputs["targets"] if t["target"] == "debian13"))
    output("compiler", COMPILER["sha256"])
    output("engine", inputs["engine"]["sha256"] if inputs["engine"] else "")
    report(f"Frozen {product} {version} at `{sha}` with Desktop `{packaging}`. "
           f"Building {len(matrix)} of {len(inputs['targets'])} targets. Reusing {', '.join(sorted(skip)) or 'none'}.")


def seal(out=Path("/out")):
    inputs = json.loads(FROZEN.read_bytes())
    previous = RELEASE / MANIFEST
    manifest = json.loads(previous.read_bytes()) if previous.exists() else None
    if os.environ["PREPARE"] == "true":
        directory = out / inputs["product"]
        for source in [*directory.glob("*.tar.gz"), *directory.glob("lopix*/REVISIONS")]:
            shutil.copyfile(source, RELEASE / source.name)
        files = [*RELEASE.glob("*.tar.gz"), RELEASE / "REVISIONS"]
        check(len(files) == 2, "expected one source archive and REVISIONS")
        product = inputs["product"]
        part = {"celest": "web", "libs": "toolkit"}.get(product, product)
        expected = {"desktop": inputs["packaging_sha"], part: inputs["source_sha"]}
        if inputs["library_pins"]:
            expected["libs"] = inputs["commits"]["lopix-libs"]
        revisions = dict(line.split() for line in (RELEASE / "REVISIONS").read_text().splitlines())
        check(revisions == expected, "exported REVISIONS disagree with the frozen commits")
        # The archive is hashed separately so builders can check it before executing any recipe.
        recipes = {}
        for pattern in ["*.sh", "arch/*", "debian/lopix*/debian/**/*", "fedora/*.spec", "openmandriva/*.spec"]:
            for path in directory.glob(pattern):
                if path.is_file() and not path.name.endswith(".tar.gz"):
                    recipes[str(path.relative_to(directory))] = digest(path)
        result = {
            "inputs": inputs, "sources": {f.name: digest(f) for f in files}, "recipes": recipes,
            "archive_sha256": digest(RECIPES / "recipes.tar"), "unpack_sha256": digest(RECIPES / "recipes.sh"),
        }
        check(not manifest or manifest == result, "regenerated recipes or source differ from the frozen manifest")
        manifest = result
        previous.write_bytes(encode(manifest))
    check(manifest and manifest["inputs"] == inputs, "no matching sealed manifest")
    for name, key in [("recipes.tar", "archive_sha256"), ("recipes.sh", "unpack_sha256")]:
        path = RECIPES / name
        if path.exists():
            check(digest(path) == manifest[key], f"cached {name} conflicts with manifest")
        output(key, manifest[key])
    output("manifest_sha", digest(previous))


if __name__ == "__main__":
    {"freeze": freeze, "seal": seal}[sys.argv[1]]()
