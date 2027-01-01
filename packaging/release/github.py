"""Small GitHub client for release assets, including drafts and staged signatures."""

import hashlib
import json
import os
import shutil
import tempfile
import urllib.parse
import urllib.request
import zipfile


def check(condition, message):
    if not condition:
        raise ValueError(message)


def digest(data):
    if isinstance(data, bytes):
        return hashlib.sha256(data).hexdigest()
    with data.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def encode(data):
    return (json.dumps(data, sort_keys=True, indent=2) + "\n").encode()


def output(name, value):
    if not isinstance(value, str):
        value = json.dumps(value, separators=(",", ":"))
    check("\n" not in value and "\r" not in value, f"invalid {name} output")
    with open(os.environ["GITHUB_OUTPUT"], "a") as file:
        print(f"{name}={value}", file=file)


def report(text):
    print(text)
    if "GITHUB_STEP_SUMMARY" in os.environ:
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as file:
            print(text, file=file)


class GitHub:
    def __init__(self, repo):
        self.repo = repo
        self.uploaded = self.downloaded = 0

    def request(self, path, *, method="GET", data=None, binary=False, dest=None):
        host = "uploads" if path.startswith("releases/") and "assets?" in path and method == "POST" else "api"
        url = f"https://{host}.github.com/repos/{self.repo}/{path}"
        request = urllib.request.Request(url, method=method, data=data)
        # Only GitHub gets the token, including when an asset redirects to storage.
        if self.repo == os.environ.get("GITHUB_REPOSITORY"):
            request.add_unredirected_header("Authorization", "Bearer " + os.environ["GH_TOKEN"])
        request.add_header("Accept", "application/octet-stream" if binary else "application/vnd.github+json")
        if data is not None:
            size = len(data) if isinstance(data, bytes) else os.fstat(data.fileno()).st_size
            request.add_header("Content-Length", str(size))
            request.add_header("Content-Type", "application/octet-stream" if host == "uploads" else "application/json")
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                if dest is not None:
                    shutil.copyfileobj(response, dest)
                    self.downloaded += dest.tell()
                    return
                body = response.read()
                self.downloaded += len(body)
                return body if binary else json.loads(body)
        except (OSError, ValueError) as error:
            raise RuntimeError(f"{method} {path} failed: {error}") from error

    def pages(self, path, field=None):
        for page in range(1, 10001):
            result = self.request(f"{path}?per_page=100&page={page}")
            items = result[field] if field else result
            check(isinstance(items, list), f"invalid listing for {path}")
            yield from items
            if len(items) < 100:
                return
        raise ValueError(f"incomplete listing for {path}")

    def lookup(self, tag):
        # A tag lookup can return 404 for a draft or a denied request. Only a
        # successful, exhaustive listing establishes that there is no release.
        matches = [item for item in self.pages("releases") if item["tag_name"] == tag]
        check(len(matches) <= 1, f"multiple releases for {tag}")
        if not matches:
            return None, {}
        release = matches[0]
        assets = {}
        for item in self.pages(f"releases/{release['id']}/assets"):
            name = item["name"]
            check(name not in assets and item["state"] == "uploaded", f"duplicate or incomplete asset {name}")
            assets[name] = item
        return release, assets

    def read(self, asset):
        data = self.request(f"releases/assets/{asset['id']}", binary=True)
        verify_digest(asset, digest(data))
        return data

    def create(self, product, version, sha, notes):
        title = {"desktop": "Lopix", "celest": "Celest", "libs": "Lopix Libraries"}.get(product, f"Lopix {product}")
        return self.request("releases", method="POST", data=encode({
            "tag_name": "v" + version, "target_commitish": sha, "name": f"{title} {version}",
            "prerelease": "-" in version, "draft": True, "body": notes,
        }))

    def upload(self, release, name, data):
        path = f"releases/{release['id']}/assets?" + urllib.parse.urlencode({"name": name})
        if isinstance(data, bytes):
            asset = self.request(path, method="POST", data=data)
            self.uploaded += len(data)
        else:
            with data.open("rb") as stream:
                asset = self.request(path, method="POST", data=stream)
            self.uploaded += data.stat().st_size
        check(asset["name"] == name and asset["state"] == "uploaded", f"incomplete upload of {name}")
        verify_digest(asset, digest(data))

    def finish(self, release):
        result = self.request(f"releases/{release['id']}", method="PATCH", data=b'{"draft":false}')
        check(result["draft"] is False, "release is still a draft")

    def restore(self, artifact_id, names, directory):
        # Extract only the exact missing files. The immutable receipt binds
        # their bytes to this release even if the Actions artifact is stale.
        check(type(artifact_id) is int and artifact_id > 0, "invalid signed artifact ID")
        with tempfile.TemporaryFile() as file:
            self.request(f"actions/artifacts/{artifact_id}/zip", binary=True, dest=file)
            with zipfile.ZipFile(file) as archive:
                for name in names:
                    with archive.open(name) as source, (directory / name).open("xb") as dest:
                        shutil.copyfileobj(source, dest)


def verify_digest(asset, expected):
    check(asset.get("digest") == "sha256:" + expected, f"missing or conflicting digest for {asset['name']}")
