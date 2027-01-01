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

The recipes of all products are here in `packaging/`. The programs contain the
library revision that they pin, not the `lopix-libs` package.

## Prepare the source

Keep six Git checkouts next to each other. Run the commands below from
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

This writes the version, turns `## Unreleased` in the changelog into that
version, commits and pushes. The new `VERSION` on `main` starts the
[Release workflow](../.github/workflows/release.yml), which

1. builds the packages of each distribution in a clean container of it, installs
   them and looks for missing libraries. These jobs have no access to the key.
2. signs them with [sign.sh](../packaging/sign.sh) and publishes the release.
   Its text comes from the changelog, or else from the commits since the last
   release.
3. waits until lopix.org offers the new version, which takes up to ten minutes.
   People then get it with their next update. The other products stay as they are.

If one distribution doesn’t build, the others are released without it. It keeps
its last version, and lopix.org shows it as outdated. Choose **Re-run failed
jobs** once the cause is gone, and its packages join the same release.

To check the result, start **Try the installer** under **Actions** of `lopix-desktop`.
It runs the public command in a container of every distribution.

You can also edit `VERSION` on GitHub, together with the version in
`manifest.toml` where there is one. A failed run changes nothing for users. Fix
the cause and choose **Re-run all jobs**.

Don't push changes to `.github/workflows/` while a release is running. GitHub then
refuses to publish it with an HTTP 403. If that happens, push the workflows of the
release to `main` again, choose **Re-run failed jobs** and then repeat the change.

To only build the packages, start the workflow by hand under **Actions**. They
are in the artifacts of the run for two weeks. In `lopix-desktop` you can choose
any product there, to try a change of the recipes on a branch. The run also signs
them with a key of its own, to show that a release would work.

The workflow signs with a key in the `release` environment of each repository. Run `sh packaging/setup-signing.sh` once to put it
there. Only workflows on `main` can use it, so whoever can push to `main` of
these repositories can release. Keep two-factor login on for them.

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

For a packaging-only fix, increment the affected recipe's `pkgrel`,
Debian revision or RPM `Release`. Reset it to 1 for each new version of the product.
Keep the same upstream archives for packaging-only rebuilds.

Run `sh tests/packaging/versions.sh` to check the translations and upgrade
order. The test uses `vercmp`, `dpkg` and `rpm` when available.
