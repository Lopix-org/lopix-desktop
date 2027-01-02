#!/bin/sh
# Builds the packages of one product in a clean container of a distribution, as root:
#   build.sh TARGET RECIPES OUT
#   build.sh targets PRODUCT      the distributions that a product is released for, as JSON
# RECIPES is the folder of the product from packaging/sources.sh. For Celest it also holds the
# engine that web/engine/pin.tsv names. Installs the packages to look for missing libraries.
set -eu
export LC_ALL=C

# TARGET and its container. The names are those of lopix.org/repo/.
images='arch archlinux:base-devel
debian13 debian:13
ubuntu2404 ubuntu:24.04
ubuntu2604 ubuntu:26.04
fedora44 fedora:44
fedora45 fedora:45
openmandriva-rock openmandriva/minimal:rock
openmandriva-rome openmandriva/minimal:rolling'
if [ "$1" = targets ]; then
    # The keyring needs OpenSSL 3.2, and Ubuntu 24.04 has 3.0.
    printf '%s\n' "$images" | awk -v product="$2" '!(product == "keyring" && $1 == "ubuntu2404") {
        printf "%s{\"target\":\"%s\",\"image\":\"%s\"}", n++ ? "," : "[", $1, $2 } END { print "]" }'
    exit
fi
here=$(cd "$(dirname "$0")" && pwd)
start=$(date +%s)
target=$1 recipes=$(cd "$2" && pwd)
mkdir -p "$3"
out=$(cd "$3" && pwd)
engine=$(find "$recipes" -maxdepth 1 -name 'ladybird-*.zst')
# Needs of these packages that are not in Lopix itself.
others() { grep -v '^lopix\|^rpmlib(\|^config(\|^$' | sort -u; }

case $target in
arch)
    pacman-key --init
    pacman-key --populate
    pacman -Syu --noconfirm --needed
    id builder >/dev/null 2>&1 || useradd --create-home builder
    cp -r "$recipes/arch" /build
    [ -z "$engine" ] || cp "$engine" /build/
    chown -R builder: /build
    cd /build
    runuser -u builder -- makepkg --printsrcinfo >/tmp/srcinfo
    sed -n 's/^\t\(make\)\{0,1\}depends = \([^<>=]*\).*/\2/p' /tmp/srcinfo | others >/tmp/needs
    xargs pacman -S --noconfirm --needed --asdeps </tmp/needs
    runuser -u builder -- env PACKAGER='Lopix <packages@lopix.org>' JOBS="$(nproc)" makepkg
    cp lopix*.pkg.tar.zst "$out/" ;;
debian* | ubuntu*)
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -q
    apt-get install -qy --no-install-recommends build-essential debhelper ${engine:+brotli zstd}
    cp -r "$recipes/debian" /build
    cd /build/lopix*/
    if [ -n "$engine" ]; then mkdir engines; cp "$engine" engines/; fi
    dpkg-buildpackage -b -us -uc
    cp ../lopix*.deb "$out/" ;;
fedora* | openmandriva*)
    family=${target%%[0-9-]*}
    # Its image is older than its packages, and new ones want the new libraries.
    [ "$target" != openmandriva-rome ] || dnf upgrade -y --refresh
    dnf install -y rpm-build make findutils tar gzip ${engine:+brotli zstd}
    mkdir -p /build/SOURCES
    cp "$recipes/$family"/* /build/SOURCES/
    [ -z "$engine" ] || cp "$engine" /build/SOURCES/
    # OpenMandriva would otherwise build for the processor of this computer.
    rpmbuild --target x86_64 --define '_topdir /build' -bb /build/SOURCES/*.spec
    cp /build/RPMS/x86_64/lopix*.rpm "$out/" ;;
*) echo "build: no target $target" >&2; exit 2 ;;
esac

ls -l "$out"
built=$(date +%s)
sh "$here/native.sh" "$target" "$out" "${PRODUCT:-${recipes##*/}}"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    echo "$target native build $((built-start)) s. Installation, upgrade check and removal $(($(date +%s)-built)) s." >>"$GITHUB_STEP_SUMMARY"
fi
while read -r file; do
    [ -f "$file" ] && [ ! -L "$file" ] || continue
    LD_LIBRARY_PATH=/opt/lopix-celest/engine/lib ldd -r "$file" 2>/dev/null |
        grep 'not found\|undefined symbol' | sed "s,^,$file:," || true
done </tmp/files >/tmp/missing
if [ -s /tmp/missing ]; then cat /tmp/missing; exit 1; fi
