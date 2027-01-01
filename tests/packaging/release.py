"""Run with python3 tests/packaging/release.py. No network, signing keys or package manager."""

import contextlib
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
import urllib.error
import zipfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "packaging/release"))

from github import GitHub, digest, encode
from publish import Publication, MANIFEST, index_name, receipt_name, repository
import publish
import source
import verify


SHA = "1" * 40
DESKTOP = "2" * 40
VERSION = "1.2.3-alpha.2"
TAG = "v" + VERSION
REPO = repository("server")


class Store(GitHub):
    """Release and Actions endpoints in memory. Fail *after* a requested write."""

    def __init__(self):
        super().__init__(REPO)
        self.release = None
        self.data = {}
        self.writes = []
        self.staged = {}
        self.fail_after = None

    def write(self, name):
        self.writes.append(name)
        if self.fail_after == name:
            self.fail_after = None
            raise ConnectionError("interrupted upload")

    def asset(self, name):
        return {"name": name, "state": "uploaded", "id": list(self.data).index(name),
                "digest": "sha256:" + digest(self.data[name])}

    def request(self, path, *, method="GET", data=None, binary=False, dest=None):
        if method == "POST" and path == "releases":
            assert self.release is None
            self.release = {"id": 1, **json.loads(data)}
            assert self.release["draft"]
            self.write("create")
            return self.release
        if method == "POST":
            name = path.split("?name=")[1]
            assert name not in self.data, f"duplicate write of {name}"
            self.data[name] = data if isinstance(data, bytes) else data.read()
            self.write(name)
            return self.asset(name)
        if method == "PATCH":
            assert self.release["draft"] and json.loads(data) == {"draft": False}
            self.release["draft"] = False
            self.write("finish")
            return self.release
        if path.startswith("releases?"):
            return [self.release] if self.release else []
        if path.startswith("releases/1/assets?"):
            return [self.asset(name) for name in self.data]
        if path.startswith("releases/assets/") and binary:
            return list(self.data.values())[int(path.split("/")[-1])]
        if path.startswith("actions/artifacts/") and binary:
            with zipfile.ZipFile(dest, "w") as archive:
                for name, content in self.staged[int(path.split("/")[2])].items():
                    archive.writestr(name, content)
            return
        raise AssertionError(f"unexpected {method} {path}")


class Sandbox(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.addCleanup(os.chdir, Path.cwd())
        os.chdir(directory.name)
        self.output = io.StringIO()
        redirect = contextlib.redirect_stdout(self.output)
        redirect.__enter__()
        self.addCleanup(redirect.__exit__, None, None, None)
        env = patch.dict(os.environ, {"GITHUB_STEP_SUMMARY": "summary", "GITHUB_OUTPUT": "output",
                                      "GITHUB_REPOSITORY": REPO, "GITHUB_SHA": SHA, "PACKAGING_SHA": DESKTOP,
                                      "PRODUCT": "server", "VERSION": VERSION, "PUBLISH": "true",
                                      "GITHUB_RUN_ATTEMPT": "1", "GITHUB_RUN_ID": "105"})
        env.start()
        self.addCleanup(env.stop)


class PublicationTests(Sandbox):
    def setUp(self):
        super().setUp()
        self.source = Path("work/release")
        self.source.mkdir(parents=True)
        (self.source / "notes.md").write_text("notes")
        (self.source / "REVISIONS").write_text("server " + SHA)
        self.manifest = {
            "inputs": {"product": "server", "version": VERSION, "source_sha": SHA, "workflow_sha": DESKTOP,
                       "packaging_sha": DESKTOP, "signing_sha": DESKTOP, "signing_sha256": "f" * 64,
                       "targets": [{"target": t} for t in ("arch", "debian13")]},
            "sources": {"REVISIONS": digest(self.source / "REVISIONS")},
        }
        self.store = Store()
        self.signed = []

    def lookup(self):
        return Publication(self.store, "server", VERSION, SHA)

    def attempt(self, *built):
        # A new signing pass would generate different bytes every time.
        for path in ["packages", "signed"]:
            if Path(path).exists():
                shutil.rmtree(path)
        for target in built:
            path = Path("work/packages-" + target)
            path.mkdir(exist_ok=True)
            (path / "BUILD").write_text(digest(encode(self.manifest)) + " " + target)
            name = f"lopix-server-1.2.3~alpha.2+1.{target}"
            (path / name).write_bytes(b"built")
            (path / "SHA256SUMS").write_text(digest(b"built") + "  " + name + "\n")
        live = self.lookup()
        if live.manifest is None:
            live.bind(self.manifest)
        ident = len(self.store.staged) + 1
        if live.plan(Path("work"), Path("packages")):
            signed = {}
            for path in Path("packages").iterdir():
                target = path.name
                self.signed.append(target)
                package = f"lopix-server-1.2.3~alpha.2+1.{target}"
                name = target + "-" + package.replace("~", "_tilde_").replace("+", "_plus_")
                signed[name] = b"built"
                index = {"repo": REPO, "tag": TAG, "product": "server", "target": target,
                         "assets": {package: {"sha256": digest(signed[name])}}}
                signed[index_name("server", target)] = encode({"index": index, "signature": f"fake-{ident}"})
            self.store.staged[ident] = signed
            Path("signed").mkdir()
            for name, content in signed.items():
                (Path("signed") / name).write_bytes(content)
        live.publish(self.source, Path("packages"), Path("signed"), ident)

    def test_interruptions_and_idempotent_retries(self):
        for stop in ("create", MANIFEST, receipt_name("arch"), "arch-lopix-server-1.2.3_tilde_alpha.2_plus_1.arch",
                     index_name("server", "arch"), "finish"):
            with self.subTest(stop=stop):
                self.store = Store()
                self.signed.clear()
                self.store.fail_after = stop
                with self.assertRaisesRegex(ConnectionError, "interrupted"):
                    self.attempt("arch")
                partial = self.store.data.copy()
                self.attempt("arch")
                writes = self.store.writes[:]
                self.attempt("arch")
                self.attempt("arch")
                self.assertEqual(writes, self.store.writes)
                self.assertFalse(self.store.release["draft"])
                self.assertTrue(partial.items() <= self.store.data.items())
                self.assertEqual(writes[0], "create")
                self.assertEqual(writes[-2:], [index_name("server", "arch"), "finish"])
                if receipt_name("arch") in partial:
                    self.assertEqual(self.signed, ["arch"])
                self.assertFalse(self.lookup().missing)

    def test_failed_distribution_then_verify_only_retry(self):
        self.attempt("arch")
        old = {"arch": {"products": {"server": "v1.1.0"}}, "debian13": {"products": {"server": "v1.0.0"}}}
        writes = self.store.writes[:]
        for _ in range(2):
            with self.assertRaisesRegex(ValueError, "not offered"):
                verify.verify(self.lookup(), lambda: old, attempts=2, interval=0)
        old["arch"]["products"]["server"] = TAG
        for _ in range(2):
            verify.verify(self.lookup(), lambda: old, attempts=1)
        self.assertIn("| debian13 | no | no | no | v1.0.0 |", self.output.getvalue())
        self.assertEqual(self.store.writes, writes)
        self.attempt("arch", "debian13")
        self.attempt("arch", "debian13")
        self.assertEqual(self.signed, ["arch", "debian13"])
        old["debian13"]["products"]["server"] = TAG
        old["arch"]["products"]["server"] = "v1.1.0"
        with self.assertRaisesRegex(ValueError, "arch"):
            verify.verify(self.lookup(), lambda: old, attempts=1)

    def test_all_packages_before_any_index_and_resume_same_signatures(self):
        self.store.fail_after = index_name("server", "arch")
        with self.assertRaises(ConnectionError):
            self.attempt("arch", "debian13")
        self.assertTrue(any(name.startswith("debian13-lopix") for name in self.store.data))
        self.attempt()
        self.attempt()
        self.assertCountEqual(self.signed, ["arch", "debian13"])
        self.assertEqual(self.store.writes[-3:], [index_name("server", t) for t in ("arch", "debian13")] + ["finish"])

    def test_conflicting_contents_stop_before_signing_or_upload(self):
        self.attempt("arch")
        writes = self.store.writes[:]
        for name in [index_name("server", "arch"), "REVISIONS",
                     next(n for n in self.store.data if n.startswith("arch-lopix"))]:
            with self.subTest(name=name), patch.dict(self.store.data, {name: b"corrupt"}):
                with self.assertRaisesRegex(ValueError, "digest"):
                    self.attempt("debian13")
        self.assertEqual(self.signed, ["arch"])
        self.assertEqual(self.store.writes, writes)
        del self.store.data[receipt_name("arch")]
        with self.assertRaisesRegex(ValueError, "without a receipt"):
            self.lookup()

    def test_native_artifacts_bound_to_this_manifest(self):
        self.attempt("arch")
        directory = Path("packages/arch")
        with self.assertRaisesRegex(ValueError, "wrong build inputs"):
            publish.native_hashes(directory, "arch", "0" * 64)
        next(directory.glob("lopix*")).write_bytes(b"changed")
        with self.assertRaisesRegex(ValueError, "native artifact digest conflict"):
            publish.native_hashes(directory, "arch", digest(encode(self.manifest)))

    def test_lost_package_and_corrupt_staged_bytes(self):
        self.attempt("debian13")
        name = next(n for n in self.store.data if n.startswith("debian13-lopix"))
        data = self.store.data.pop(name)
        writes = self.store.writes[:]
        with patch.dict(self.store.staged[1], {name: b"changed"}):
            with self.assertRaisesRegex(ValueError, "signed asset conflict"):
                self.attempt()
        self.assertEqual(self.store.writes, writes)
        self.attempt()
        self.attempt()
        self.assertEqual(self.store.data[name], data)
        self.assertEqual(self.signed, ["debian13"])

    def test_refuse_another_commit_or_untracked_release(self):
        self.attempt("arch")
        with self.assertRaisesRegex(ValueError, "another commit"):
            Publication(self.store, "server", VERSION, "3" * 40)
        del self.store.data[MANIFEST]
        with self.assertRaisesRegex(ValueError, "no input manifest"):
            self.lookup()

    def test_source_conflict_before_writing_a_draft(self):
        (self.source / "REVISIONS").write_text("different commit")
        with self.assertRaisesRegex(ValueError, "source conflict"):
            self.attempt("arch")
        self.assertEqual(self.store.writes, [])

    def test_missing_index_cannot_resume_with_expired_artifact(self):
        self.store.fail_after = "arch-lopix-server-1.2.3_tilde_alpha.2_plus_1.arch"
        with self.assertRaises(ConnectionError):
            self.attempt("arch")
        writes = self.store.writes[:]
        with patch.object(self.store, "restore", side_effect=RuntimeError("artifact expired")):
            with self.assertRaisesRegex(RuntimeError, "expired"):
                self.attempt("arch")
        self.assertTrue(self.store.release["draft"])
        self.assertEqual(self.store.writes, writes)
        self.assertEqual(self.signed, ["arch"])

    def test_signing_snapshot_checked_before_lookups(self):
        (self.source / MANIFEST).write_bytes(encode(self.manifest))
        os.environ["MANIFEST_SHA"] = digest(self.source / MANIFEST)
        with patch.object(publish, "packaging_sha", return_value=DESKTOP), patch.object(publish, "GitHub") as client:
            with self.assertRaisesRegex(ValueError, "signing checkout"):
                publish.main("plan")
            client.assert_not_called()

    def test_lookups_fail_closed_and_paginate_drafts(self):
        api = GitHub(REPO)
        for error in [urllib.error.HTTPError("github", status, "failed", {}, None) for status in (401, 403, 404, 500)] + [
                TimeoutError("timeout")]:
            with patch.dict(os.environ, {"GH_TOKEN": "fake"}), patch("urllib.request.urlopen", side_effect=error):
                with self.assertRaisesRegex(RuntimeError, "GET releases"):
                    Publication(api, "server", VERSION, SHA)
        draft = {"id": 12, "tag_name": TAG, "draft": True, "target_commitish": SHA}
        with patch.object(api, "request", side_effect=[[{"tag_name": "earlier"}] * 100, [draft], []]):
            self.assertEqual(Publication(api, "server", VERSION, SHA).release, draft)
        with patch.object(api, "request", return_value=[]):
            self.assertIsNone(Publication(api, "server", VERSION, SHA).release)


class InputsTests(Sandbox):
    def test_images_are_frozen_by_digest(self):
        actual = subprocess.check_output

        def resolve(args, **kwargs):
            if args[0] == "skopeo":
                return "sha256:" + "a" * 64
            return actual(args, **kwargs)

        with patch.object(subprocess, "check_output", side_effect=resolve):
            frozen = source.targets("keyring", [])
        self.assertEqual(len(frozen), 7)
        self.assertNotIn("ubuntu2404", [t["target"] for t in frozen])
        self.assertTrue(all("@sha256:" in t["image"] for t in frozen))
        self.assertEqual(frozen, source.targets("keyring", frozen))
        frozen[0]["image"] = "archlinux:latest"
        with self.assertRaisesRegex(ValueError, "invalid image digest"):
            source.targets("keyring", frozen)

    def test_retry_freezes_selected_sources_and_reuses_builds(self):
        desktop = Path("src/lopix-desktop").resolve()
        (desktop / "packaging").mkdir(parents=True)
        (desktop / "packaging/sign.sh").write_text("signing implementation")
        (desktop / "packaging/inputs.sh").write_text("echo lopix-desktop lopix-server")
        product = desktop.parent / "lopix-server"
        (product / ".github/workflows").mkdir(parents=True)
        caller = product / ".github/workflows/release.yml"
        caller.write_text(f"  uses: Lopix-org/lopix-desktop/.github/workflows/release.yml@{DESKTOP}\n")
        (product / "VERSION").write_text(VERSION)
        (product / "CHANGELOG.md").write_text("## " + VERSION + "\nRelease notes.")
        matrix = [{"target": "arch", "image": "pinned"}, {"target": "debian13", "image": "pinned"}]
        api = Store()
        api.pages = lambda path, *args: [{"name": "packages-arch", "expired": False}] if path.startswith("actions") else []
        with (patch.object(source, "DESKTOP", desktop), patch.object(source, "GitHub", return_value=api),
              patch.object(source, "packaging_sha", return_value=DESKTOP), patch.object(source, "git", return_value=""),
              patch.object(source, "checkout", return_value=SHA) as checkout, patch.object(source, "targets", return_value=matrix)):
            source.freeze()
            checkout.assert_called_once_with("lopix-server", SHA, history=True)
            inputs = source.FROZEN.read_bytes()
            self.assertEqual(json.loads(inputs)["commits"], {"lopix-desktop": DESKTOP, "lopix-server": SHA})
            output = Path("out/server")
            (output / "lopix-server").mkdir(parents=True)
            (output / "lopix-server/REVISIONS").write_text(f"server {SHA}\ndesktop {DESKTOP}\n")
            (output / "server.tar.gz").write_text("source")
            (output / "build.sh").write_text("recipe")
            source.RECIPES.mkdir()
            (source.RECIPES / "recipes.tar").write_text("tar")
            (source.RECIPES / "recipes.sh").write_text("unpack")
            os.environ["PREPARE"] = "true"
            source.seal(output.parent)
            saved = (source.RELEASE / MANIFEST).read_bytes()
            os.environ["GITHUB_RUN_ATTEMPT"] = "2"
            Path("output").write_text("")
            source.freeze()
            self.assertEqual(source.FROZEN.read_bytes(), inputs)
            result = dict(s.split("=", 1) for s in Path("output").read_text().splitlines())
            self.assertEqual(json.loads(result["targets"]), matrix[1:])
            self.assertEqual(result["prepare"], "false")
            os.environ["PREPARE"] = "false"
            source.seal(output.parent)
            self.assertEqual((source.RELEASE / MANIFEST).read_bytes(), saved)
            (source.RECIPES / "recipes.tar").write_text("corrupt")
            with self.assertRaisesRegex(ValueError, "conflicts with manifest"):
                source.seal(output.parent)
            caller.write_text("uses: Lopix-org/lopix-desktop/.github/workflows/release.yml@main")
            with self.assertRaisesRegex(ValueError, "pin mismatch"):
                source.freeze()


if __name__ == "__main__":
    unittest.main()
