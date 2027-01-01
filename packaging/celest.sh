#!/bin/sh
# Builds and installs Celest, for the recipes of every distribution.
#   celest.sh build SOURCE ENGINES COMPILER
#   celest.sh install SOURCE ENGINES DESTDIR
# SOURCE is the unpacked archive of packaging/sources.sh. ENGINES holds the release of Ladybird that
# web/engine/pin.tsv names, unchanged. Its checksum was pinned after checking the signature, and
# the Makefile checks it again before it unpacks the file.
set -eu
step=$1 source=$(cd "$2" && pwd) engines=$(cd "$3" && pwd)
web=$source/web
pin() { sed -n "s/^$1	//p" "$web/engine/pin.tsv"; }
version=$(pin version)
celest() {
    make -C "$web" --no-print-directory PREFIX=/usr ENGINES="$engines" \
        FICSH_ROOT=../toolchain FICSHC=../toolchain/build/ficshc --assume-old="$engines/$version/ENGINE" "$@"
}
case $step in
build)
    # A relative path, because the compiler writes it into its messages.
    ln -sfn "$(cd "$4" && pwd)" "$source/toolchain"
    rev=$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' "$web/dependencies.lock")
    mkdir -p "$web/build" "$engines/$version"
    cp -R "$source/libs/$rev" "$web/build/lopix-libs-$rev"
    touch "$web/build/lopix-libs-$rev/.ready"
    echo "$version $(pin protocol)" >"$engines/$version/ENGINE"
    celest lopix-celest ;;
install) celest install DESTDIR="$4" ;;
*) sed -n '2,7s/^# \{0,1\}//p' "$0" >&2; exit 2 ;;
esac
