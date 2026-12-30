# Build Lopix packages

Use a disposable x86-64 Linux build environment. These development packages
include an experimental keyring. Use test accounts and synthetic data only.
To try the desktop without installing it, use the windowed demo instead.

## Prepare the source

Keep six Git checkouts next to each other. Run the commands below from
`lopix-desktop`, alongside `lopix-apps`, `lopix-composite`, `lopix-keyring`,
`lopix-libs` and `lopix-server`. Use GNU Make, Git, GNU tar, gzip and
FicshScript 26.3.4.1. The toolchain directory must include `build/ficshc`,
`std/` and `LICENSE.md`.

```sh
export FICSH_ROOT=/path/to/FicshScript
make -f package.mk recipes
```

The [export script](../packaging/sources.sh) reads each repository’s
checked-out commit. Uncommitted changes are excluded. Commit changes to
the packaging files before running the export. The library checkout must
contain every revision pinned by Apps, Desktop and Keyring. Desktop and
Keyring must pin the same revision.

Look under `build/pkg/` for the source and toolchain archives and the
generated recipes. The source archive’s `REVISIONS` file identifies each
input. To include a maintainer address, set `LOPIX_MAINTAINER_EMAIL` before
generating recipes. The default is local to the build machine.

## Check the installation layout

Run the package tests on an Arch build host with Bubblewrap and binutils.
To inspect the files without installing them, stage into a fresh directory.

```sh
make -f package.mk package-test
make -f package.mk stage DISTRO=arch DESTDIR="$PWD/build/stage-arch"
```

Use `DISTRO=debian` for the Debian layout. For Fedora, set `DISTRO=fedora`
and `FEDORA_RELEASE=44` or `45`. The release selects the target’s OpenSSL
library. The [file list](../packaging/tree.tsv) maps each package to its
installed paths. Staging skips automatic keyring login integration.

## Build a native package

Run the distribution’s builder inside a clean environment for that target.

| Target | Location under `build/pkg/` | Build step |
| --- | --- | --- |
| Arch and CachyOS | `arch/` | Run `makepkg` as an unprivileged user. |
| Debian and Ubuntu | `debian/lopix-<version>/` | Run `dpkg-buildpackage -b -us -uc`. |
| Fedora | `fedora/` | Put both archives in the RPM sources directory and run `rpmbuild -bb lopix.spec`. |

The desktop uses the current login manager. The native Arch package requires
the keyring login component for [SDDM](../packaging/login/README.md).
Debian 13 recommends it for [greetd](../packaging/debian/greetd.md).
Ubuntu and Fedora support manual unlock. Existing Secret Service providers
take precedence. Lopix leaves saved passwords with their original provider.

## Test bundle

For a ZIP that also includes Lopix Web, prepare the pinned browser engine
in an adjacent `lopix-web` checkout, then run `make -f package.mk bundle`.
The result is `build/pkg/bundle/lopix.zip`. Try it only in a disposable
guest. The installer includes manual keyring support by default on fresh
installs. Use `--no-keyring` to omit it.

Keep matching source archives, build scripts and third-party notices with
the binaries. See [NOTICE](../NOTICE) for artwork and branding terms.
