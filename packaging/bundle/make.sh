#!/bin/sh
# One zip with everything, to try Lopix on another computer. Only for that: nothing
# in it may be published before the licenses are decided.
#   make.sh SOURCES OUT       SOURCES is built, see package.mk
set -eu
here=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$1" && pwd)
mkdir -p "$2"
out=$(cd "$2" && pwd)
web=${LOPIX_WEB_REPO:?}
work=$out/work
rm -rf "$work"
mkdir -p "$work/lopix/depends" "$work/tree"
for system in arch debian fedora; do
    sh "$here/../tree.sh" stage "$src" "$system" "$work/$system"
    cp "$here/../$system/depends.tsv" "$work/lopix/depends/$system.tsv"
done
# What is the same everywhere goes into one tree, the rest stays with its system.
(cd "$work/arch" && find . \( -type f -o -type l \)) | while IFS= read -r file; do
    same=yes
    for system in debian fedora; do
        if [ -L "$work/arch/$file" ]; then
            [ "$(readlink "$work/arch/$file")" = "$(readlink "$work/$system/$file" || true)" ] || same=no
        else
            cmp -s "$work/arch/$file" "$work/$system/$file" || same=no
        fi
    done
    [ $same = yes ] || continue
    mkdir -p "$work/tree/$(dirname "$file")"
    mv "$work/arch/$file" "$work/tree/$file"
    rm "$work/debian/$file" "$work/fedora/$file"
done
find "$work/arch" "$work/debian" "$work/fedora" -mindepth 1 -type d -empty -delete
make -C "$web" --no-print-directory install DESTDIR="$work/tree" PREFIX=/usr >/dev/null
install -m 755 "$here/lopix-uninstall" "$work/tree/usr/bin/lopix-uninstall"
tar --sort=name --owner=0 --group=0 --numeric-owner -cf - -C "$work" tree arch debian fedora | gzip -n -6 >"$work/lopix/lopix.tar.gz"
cp "$here/install.sh" "$work/lopix/"
cp "$here/web.tsv" "$work/lopix/depends/"
basename "$src" | sed 's/^lopix-//' >"$work/lopix/VERSION"
(cd "$work/lopix" && find . -type f ! -name SHA256SUMS | sort | xargs sha256sum >SHA256SUMS)
rm -f "$out/lopix.zip"
(cd "$work" && zip -q -r -0 "$out/lopix.zip" lopix)
rm -rf "$work"
ls -l "$out/lopix.zip"
