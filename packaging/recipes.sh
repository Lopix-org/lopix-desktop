#!/bin/sh
# Carry the source and the compiler once, without either expanded tree.
#   recipes.sh pack OUT PRODUCT ARCHIVE     after adding build.sh, native.sh and any engine
#   recipes.sh unpack ARCHIVE WORK          restores WORK/PRODUCT without Git
set -eu
export LC_ALL=C
umask 022
fail() { echo "recipes: $1" >&2; exit 1; }
check_product() {
    case $1 in
        server|composite|desktop|keyring|apps|libs|celest) ;;
        *) fail "unknown product $1" ;;
    esac
}

pack() {
    cd "$1"
    product=$2
    check_product "$product"
    set -- "$product"/lopix-*.tar.gz "$product"/debian/*.orig.tar.gz \
        "$product"/arch/ficshscript-*.tar.gz "$product"/debian/*.orig-ficshscript.tar.gz
    [ "$#" = 4 ] && cmp "$1" "$2" && cmp "$3" "$4" || fail 'source or compiler archives disagree'
    # The Debian orig file preserves the distribution version, the Debian
    # directory the source version, and the Arch compiler its upstream name.
    set -- "$product/build.sh" "$product"/debian/*.orig.tar.gz "$product"/debian/lopix-*/debian \
        "$product"/arch/ficshscript-*.tar.gz "$product/arch/PKGBUILD" \
        "$product"/fedora/*.spec "$product"/openmandriva/*.spec
    for file in "$product/native.sh" "$product"/arch/*.install; do
        [ ! -f "$file" ] || set -- "$@" "$file"
    done
    if [ "$product" = celest ]; then
        engine=
        for file in "$product"/ladybird-*.zst; do
            [ -f "$file" ] && [ -z "$engine" ] || fail 'expected one Celest engine'
            engine=$file
        done
        set -- "$@" "$engine"
    fi
    tar --sort=name --owner=0 --group=0 --numeric-owner --mtime=@1 -cf - "$@"
}

unpack() {
    mkdir -p "$2"
    dest=$(cd "$2" && pwd)
    work=$(mktemp -d "$dest/.recipes.XXXXXX")
    trap 'rm -rf "$work"' EXIT
    tar -xf "$1" -C "$work"
    cd "$work"
    set -- *
    [ "$#" = 1 ] || fail 'expected one product'
    product=$1
    check_product "$product"
    [ ! -e "$dest/$product" ] || fail "$dest/$product already exists"
    cd "$product"
    set -- debian/lopix-*/debian
    [ "$#" = 1 ] && [ -d "$1" ] || fail 'expected one Debian recipe'
    name=${1#debian/}
    name=${name%/debian}
    set -- debian/*.orig.tar.gz arch/ficshscript-*.tar.gz
    [ "$#" = 2 ] && [ -f "$1" ] && [ -f "$2" ] || fail 'expected one source and one compiler'
    source=$1 compiler=$2
    cp "$source" "$name.tar.gz"
    cp "$source" "arch/$name.tar.gz"
    for family in fedora openmandriva; do cp "$name.tar.gz" "$compiler" "$family/"; done
    cp "$compiler" "${source%.tar.gz}-ficshscript.tar.gz"
    tar -xzf "$source"
    tar -xzf "$source" -C debian
    tar -xzf "$compiler" -C "debian/$name"
    mv "debian/$name"/ficshscript-* "debian/$name/ficshscript"
    mv "$work/$product" "$dest/"
}

case ${1:-}:$# in
    pack:4) pack "$2" "$3" >"$4" ;;
    unpack:3) unpack "$2" "$3" ;;
    *) fail 'usage: recipes.sh pack OUT PRODUCT ARCHIVE | unpack ARCHIVE WORK' ;;
esac
