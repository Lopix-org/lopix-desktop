#!/bin/sh
# Build a test ZIP with the installer, binaries and matching Lopix source.
#   make.sh SOURCES OUT       SOURCES is built, see package.mk
set -eu
here=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$1" && pwd)
mkdir -p "$2"
out=$(cd "$2" && pwd)
web=$(cd "${LOPIX_WEB_REPO:?}" && pwd)
work=$out/work
rm -rf "$work"
mkdir -p "$work/lopix/depends" "$work/lopix/source" "$work/tree"
cp "$src.tar.gz" "$work/lopix/source/"
cp "$src/desktop/LICENSE" "$src/desktop/NOTICE" "$src/REVISIONS" "$work/lopix/"
# Compare every additional layout to Arch to collect the shared files once.
set -- debian fedora44 fedora45 openmandriva
for overlay in arch "$@"; do
    case $overlay in
        fedora*) system=fedora; export FEDORA_RELEASE=${overlay#fedora} ;;
        *) system=$overlay ;;
    esac
    sh "$here/../tree.sh" stage "$src" "$system" "$work/$overlay" \
        lopix-server lopix-composite lopix-desktop lopix-apps \
        lopix-larp lopix-explorer lopix-lopad lopix-crisp lopix-helix lopix-taskmanager
    sh "$here/../tree.sh" stage "$src" "$system" "$work/optional/$overlay" \
        lopix-keyring lopix-keyring-desktop
    cp "$here/../$system/depends.tsv" "$work/lopix/depends/$system.tsv"
done
# What is the same everywhere goes into one tree, the rest stays with its system.
(cd "$work/arch" && find . \( -type f -o -type l \)) | while IFS= read -r file; do
    same=yes
    for system; do
        if [ -L "$work/arch/$file" ]; then
            [ "$(readlink "$work/arch/$file")" = "$(readlink "$work/$system/$file" || true)" ] || same=no
        else
            cmp -s "$work/arch/$file" "$work/$system/$file" || same=no
        fi
    done
    [ $same = yes ] || continue
    mkdir -p "$work/tree/$(dirname "$file")"
    mv "$work/arch/$file" "$work/tree/$file"
    for system; do rm "$work/$system/$file"; done
done
for overlay in arch "$@"; do find "$work/$overlay" -mindepth 1 -type d -empty -delete; done
# The commit that Celest is on, never its working files, as sources.sh does for the others.
# The engine is large: it stays where the checkout has it, and is checked against its pin.
mkdir "$work/web"
webrev=$(git -C "$web" rev-parse --verify HEAD)
git -C "$web" archive --format=tar --output="$work/web.tar" "$webrev" -- \
    LICENSE NOTICE Makefile dependencies.lock src data engine fetch agent helper
tar -xf "$work/web.tar" -C "$work/web"
gzip -n <"$work/web.tar" >"$work/lopix/source/lopix-web.tar.gz"
rm "$work/web.tar"
engines=${ENGINES:-$(dirname "$(git -C "$web" rev-parse --path-format=absolute --git-common-dir)")/build/engine}
libs=$(cd "${LOPIX_LIBS_REPO:?}" && pwd)
# Web can pin a different library revision from Desktop and Apps.
web_libs=$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' "$work/web/dependencies.lock")
[ "${#web_libs}" = 40 ] || exit 1
if ! grep -Fxq "libs $web_libs" "$src/REVISIONS"; then
    git -C "$libs" archive --format=tar.gz --output="$work/lopix/source/lopix-libs-$web_libs.tar.gz" \
        "$web_libs" -- src VERSION LICENSE NOTICE
    printf 'libs %s\n' "$web_libs" >>"$work/lopix/REVISIONS"
fi
# Ficsh embeds standard library paths in diagnostics. Use a relative include path
# here too, just as tree.sh does for the other programs.
ln -s "$src/toolchain" "$work/toolchain"
make -C "$work/web" --no-print-directory install DESTDIR="$work/tree" PREFIX=/usr ENGINES="$engines" \
    FICSH_ROOT=../toolchain FICSHC=../toolchain/build/ficshc LOPIX_LIBS_REPO="$libs" >/dev/null
if LC_ALL=C grep -alF -e "$HOME/" -e "$work/" -e "$(readlink -f "$src/toolchain")/std/" \
    "$work/tree/usr/bin/lopix-celest" "$work/tree/usr/bin/lopix-celest-agent" "$work/tree/usr/bin/lopix-celest-fetch"; then
    echo "Celest contains a local build path" >&2
    exit 1
else
    [ "$?" -eq 1 ] || exit 1
fi
install -m 755 "$here/lopix-uninstall" "$work/tree/usr/bin/lopix-uninstall"
tar --sort=name --owner=0 --group=0 --numeric-owner -cf - -C "$work" tree arch "$@" optional | gzip -n -6 >"$work/lopix/lopix.tar.gz"
cp "$here/install.sh" "$work/lopix/"
cp "$here/web.tsv" "$work/lopix/depends/"
printf 'web %s\n' "$webrev" >>"$work/lopix/REVISIONS"
# The bundle shares the source release. REVISIONS identifies the Web build.
basename "$src" | sed 's/^lopix-//' >"$work/lopix/VERSION"
(cd "$work/lopix" && find . -type f ! -name SHA256SUMS | sort | xargs sha256sum >SHA256SUMS)
rm -f "$out/lopix.zip"
(cd "$work" && zip -q -r -0 "$out/lopix.zip" lopix)
rm -rf "$work"
ls -l "$out/lopix.zip"
