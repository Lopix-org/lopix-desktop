# Build Lopix packages

Use a disposable x86-64 Linux build environment. These development packages
include an experimental keyring. Use test accounts and synthetic data only.
To try the desktop without installing it, use the windowed demo instead.

## One product per repository

Every repository is a product with its own version and its own GitHub release.
One can be updated without the others, and other projects can use a single part.

| Product | Repository | Packages |
| --- | --- | --- |
| `server` | `lopix-server` | `lopix-server` |
| `composite` | `lopix-composite` | `lopix-composite` |
| `keyring` | `lopix-keyring` | `lopix-keyring`, `lopix-keyring-login` |
| `desktop` | `lopix-desktop` | `lopix-desktop`, `lopix-keyring-desktop`, and `lopix`, which installs everything a desktop needs |
| `apps` | `lopix-apps` | `lopix-larp`, `lopix-explorer`, `lopix-lopad`, `lopix-crisp`, `lopix-helix`, `lopix-taskmanager`, and `lopix-apps`, which installs all six |
| `celest` | `lopix-web` | `lopix-celest` |
| `libs` | `lopix-libs` | `lopix-libs`, the library as source |

A package needs the exact version of another one only within its own product.
Between products any version will do. If the desktop starts to need something
new from the server, release the server first and give the dependency a minimum
in the three desktop recipes, such as `lopix-server>=1.1.0`.

Every product is released for Arch Linux (also used by CachyOS), Debian 13,
Ubuntu 24.04 and 26.04, Fedora 44 and 45, and OpenMandriva Rock and ROME. The
list is in [build.sh](../packaging/build.sh). Ubuntu 24.04 has OpenSSL 3.0, so there
is no keyring for it, and Crisp plays no videos there because it needs FFmpeg 7.

The recipes of all products are here in `packaging/`. Each program builds
against the library revision in its own `dependencies.lock` file.

## Prepare the source

For a single product, [inputs.sh](../packaging/inputs.sh) lists the checkouts
to place side by side. For example, Server needs just Server and Desktop.
From `lopix-desktop` with `FICSH_ROOT` set, run

```sh
sh packaging/inputs.sh server
LOPIX_SELECTIVE=1 sh packaging/sources.sh build/pkg server
```

The aggregate export also prepares the combined source tree used by the
layout and bundle tests. Keep six Git checkouts next to each other and run it from
`lopix-desktop`, alongside `lopix-apps`, `lopix-composite`, `lopix-keyring`,
`lopix-libs` and `lopix-server`. Use GNU Make, Git, GNU tar, gzip and
FicshScript 26.3.4.2. The toolchain directory must include `build/ficshc`,
`std/` and `LICENSE.md`.

```sh
export FICSH_ROOT=/path/to/FicshScript
make -f package.mk recipes                     # all but Celest and the library
make -f package.mk recipes PRODUCTS=celest     # needs lopix-web next to the others
```

The [export script](../packaging/sources.sh) reads each repository’s
checked-out commit. Uncommitted changes are excluded. Commit changes to
the packaging files before running the export. The library checkout must
contain every revision pinned by Apps, Desktop and Keyring. Desktop and
Keyring must pin the same revision, or neither can be built.

Look under `build/pkg/PRODUCT/` for the source archive and the generated
recipes. The source archive’s `REVISIONS` file identifies each
input. To include a maintainer address, set `LOPIX_MAINTAINER_EMAIL` before
generating recipes. The default is local to the build machine.

## Check the installation layout

Run the package tests on an Arch build host with Bubblewrap and binutils.
To inspect the files without installing them, stage into a fresh directory.

```sh
make -f package.mk package-test
make -f package.mk stage DISTRO=arch DESTDIR="$PWD/build/stage-arch"
```

Use `DISTRO=debian` for the Debian layout or `DISTRO=openmandriva` for
OpenMandriva. For Fedora, set `DISTRO=fedora` and `FEDORA_RELEASE=44` or
`45`. The release selects the target’s OpenSSL library.
The [file list](../packaging/tree.tsv) maps each package to its
installed paths. Staging skips automatic keyring login integration.

## Build a native package

Run the distribution’s builder inside a clean environment for that target.

`build.sh` does all of this in a clean container, as root. It also installs the
packages and looks for missing libraries. For Celest, put the engine that
`engine/pin.tsv` names into the folder with the recipes first.

```sh
sh packaging/build.sh debian13 build/pkg/server /tmp/packages
```

[native.sh](../packaging/native.sh) makes a temporary candidate repository
in the container. Pacman, APT or DNF resolves dependencies, installs the
candidate, removes it and installs it again. The test compares package names
and installed versions with the built files. Only the local candidate repository
accepts unsigned packages. Other Lopix products come from the public repository
after checking its key fingerprint. A missing required product fails this target.
Ubuntu 24.04 omits the Keyring dependency and the desktop keyring package.

The release jobs set `LOPIX_UPGRADE=1` and `LOPIX_VERSION` to the proposed
version. If lopix.org offers a different version, the test installs that first
and upgrades it from the candidate repository. These checks change package
sources and install and remove software. Discard the container afterward.

Or use the distribution’s own tools.

| Target | Location under `build/pkg/PRODUCT/` | Build step |
| --- | --- | --- |
| Arch and CachyOS | `arch/` | Run `makepkg` as an unprivileged user. |
| Debian and Ubuntu | `debian/lopix*-<version>/` | Run `dpkg-buildpackage -b -us -uc`. |
| Fedora | `fedora/` | Put both archives in the RPM sources directory and run `rpmbuild -bb` with the spec. |
| OpenMandriva Rock and ROME | `openmandriva/` | Put both archives in the RPM sources directory and run `rpmbuild -bb` with the spec on the target. |

The two RPM recipes of a product share a [template](../packaging/rpm).
Use the spec generated for your distribution. OpenMandriva uses
`lib64crypto3` on both channels. Check each channel’s package names
against a fresh copy of its main repository index before a release.

```sh
OPENMANDRIVA=rock sh packaging/check-names.sh build/index openmandriva
OPENMANDRIVA=rolling sh packaging/check-names.sh build/index openmandriva
```

These checks use cached indexes when available. Choose an empty directory
to refresh them. Test login, upgrades and removal in a guest for each target.

The desktop uses the current login manager. On Arch, install
`lopix-keyring-login` to unlock the keyring with [SDDM](../packaging/login/README.md).
Debian 13 recommends it for [greetd](../packaging/debian/greetd.md).
Ubuntu, Fedora and OpenMandriva use manual unlock. Existing Secret Service providers
take precedence. Lopix leaves saved passwords with their original provider.

## Test bundle

For a ZIP that also includes Celest, prepare the pinned browser engine
in an adjacent `lopix-web` checkout, then run `make -f package.mk bundle`.
The result is `build/pkg/bundle/lopix.zip`. Try it only in a disposable
guest. The installer includes manual keyring support by default on fresh
installs. Use `--no-keyring` to omit it.

Keep matching source archives, build scripts and third-party notices with
the binaries. See [NOTICE](../NOTICE) for artwork and branding terms.

## Release one product

```sh
sh packaging/release.sh celest 1.0.0-alpha.3
```

This updates the version and changelog, commits and pushes. A change to
`VERSION` on `main` starts the [Release workflow](../.github/workflows/release.yml).
To rehearse, run it manually with **Publish** off. Desktop can rehearse any
product on a branch. A rehearsal uses a temporary signing key and keeps the
signed example for three days.

### Inputs and publication

Sibling workflows set both the ref in `uses` and the `packaging_sha` input to
the same full, reviewed Desktop commit. Update these together after that commit
is available on GitHub. Give the caller `contents: write`, `actions: read` and
`secrets: inherit`. Without the last one the signing step gets no key, although
the key belongs to the `release` environment.
Desktop itself uses the triggering commit. Only the product’s own repository
can publish it.

1. Source preparation saves the chosen commits, library pins, compiler and
   optional engine checksums and target image digests in the `frozen` artifact.
   It checks cached downloads and exports just the selected repositories.
   [recipes.sh](../packaging/recipes.sh) packs one source archive, one compiler
   and any engine alongside the native recipes. The `release-manifest.json`
   file records the frozen inputs, source and recipe hashes, and signing script
   and workflow revisions. Every target checks the archive and unpacker before
   running them.
2. Each distribution builds and checks its own packages. The resulting
   artifact includes their checksums and the manifest digest. A distribution
   that fails keeps the version already offered there. Successful distributions
   can ship immediately.
3. One writer per product and version checks the manifest, its independent
   checkout of Desktop and any existing release assets. Only this job uses
   the protected `release` environment. Its signing step runs only for new
   targets. [sign.sh](../packaging/sign.sh) signs the packages and indexes.
   The workflow saves those exact bytes in an Actions artifact before upload.
4. Publication starts with a draft. The manifest and each `SHA256-TARGET.json`
   record bind the native and signed digests to the selected inputs. Package
   files go up before the indexes that lopix.org watches. The draft becomes
   public after the last index. The release notes use the changelog or recent
   commit subjects.
5. A separate read-only job checks all published targets, including any
   completed in previous attempts. The summary shows build, signing,
   publication and the actual version offered on each target. The site sync
   runs independently. The verifier checks up to 45 times, 20 seconds apart.

The job summaries also record preparation, build and installation timings,
cache hits, skipped builds, signing, publication and discovery. The runner
report shows queue time when available, elapsed runner minutes through the
report step and compressed artifact sizes. Publication counts API response
and upload bytes. These figures exclude network overhead and billing rounding.

### Recover an interrupted release

| What happened | What to do |
| --- | --- |
| A distribution failed | Fix the external cause and choose **Re-run failed jobs**. The new packages join the existing release. |
| An upload stopped or the release is still a draft | Retry the failed job. It checks the saved digests, restores missing files from the signed artifact and finishes the draft. Matching targets succeed without another upload or signature. |
| Publication succeeded but the site timed out | Re-run only **verify**, or run [Verify a release on lopix.org](../.github/workflows/verify-release.yml) in Desktop with the product and version without `v`. Check the server’s `lopix-sync` log if the expected version stays missing. |
| A lookup failed | Check the reported HTTP status, repository permissions or connection. Retry after correcting the cause. Only a successful listing can establish that a release is absent. |
| A digest, commit or manifest conflicts | Stop and inspect the original run. The workflow refuses to overwrite assets or adopt an older release without a manifest. A source or packaging change needs a new version. |

**Re-run all jobs** reuses frozen inputs and completed artifacts from the
same run. The workflow requests 30 days of retention. If an incomplete
target’s signed artifact expires, recovery requires the original signed
bytes. Do not replace them with new signatures under the same version.

Keep workflow changes out of an active release. If GitHub refuses publication
with HTTP 403 after a workflow change, check permissions and the workflow
revision before retrying. To check the public command after publication,
start **Try the installer** in Desktop.

Set up the signing key once with `sh packaging/setup-signing.sh`. Only
`main` can use each repository’s `release` environment. Protect that branch
and require two-factor authentication for maintainers.

For offline failure and retry checks, run these from Desktop with Python
3.11 or newer and jq. The fixtures use a disposable store, simulated
signatures and fake package managers.

```sh
python3 tests/packaging/release.py
sh tests/packaging/native.sh
```

## Release versions

Each product has its version in `VERSION`, and in `manifest.toml` where there is
one. `release.sh` changes both, and the exporter checks that they agree.
Celest's engine keeps its own version.
The bundle records the Celest commit in `REVISIONS` and shows the desktop's
version at install time.

Use `MAJOR.MINOR.PATCH` with a numbered `-alpha.N`, `-beta.N` or `-rc.N`
suffix before a stable release. Start each series at 1. For example,
`1.0.0-alpha.2` precedes `1.0.0-beta.1`, then `1.0.0-rc.1`, then `1.0.0`.
After release, use `1.0.1` for fixes, `1.1.0` for compatible features and
`2.0.0` for breaking changes. A `-dev` build before the first alpha gets
an `alpha.0` suffix with the commit time and a digest of the source revisions.

| Where the version appears | First alpha | Stable |
| --- | --- | --- |
| Programs, source and ZIP installer | `1.0.0-alpha.1` | `1.0.0` |
| Arch package | `1.0.0alpha.1-1` | `1.0.0-1` |
| Debian or Ubuntu package | `1.0.0~alpha.1-1` | `1.0.0-1` |
| Fedora 45 package | `1.0.0~alpha.1-1.fc45` | `1.0.0-1.fc45` |
| OpenMandriva package, before the distribution tag | `1.0.0~alpha.1-1` | `1.0.0-1` |

The release workflow currently publishes revision 1. Once indexed, that
version is immutable. A packaging-only revision needs a distinct release
identity and consistent ordering in Arch, Debian and RPM before it can ship.

Run `sh tests/packaging/versions.sh` to check the translations and upgrade
order. The test uses `vercmp`, `dpkg` and `rpm` when available.
