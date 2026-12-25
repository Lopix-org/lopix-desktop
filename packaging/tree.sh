#!/bin/sh
# The files of the packages, from packaging/tree.tsv. See docs/packaging.md.
#   tree.sh build SOURCES                           compile every program once
#   tree.sh stage SOURCES DISTRIBUTION DESTDIR [PACKAGE...]
#   tree.sh list DISTRIBUTION PACKAGE               one line per file: kind path
# SOURCES holds server, composite, desktop, apps and libs/REVISION, as
# packaging/sources.sh lays them out. build needs FICSH_ROOT, the folder with
# build/ficshc and std. FLAGS and JOBS are optional.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
tab=$(printf '\t')
fail() { printf 'tree: %s\n' "$1" >&2; exit 1; }
rows() { sed -e '/^#/d' -e '/^$/d' "$here/tree.tsv"; }

# Sets the places of one distribution and `replace`, which fills them in.
places() {
    [ -f "$here/$1/places" ] || fail "no such distribution: $1"
    replace=$(sed -n 's|^\([A-Z]*\)=\(.*\)$|s,@\1@,\2,g|p' "$here/$1/places")
}
filled() { printf '%s\n' "$1" | sed "$replace"; }

# One program: PROGRAM is repository:path. Only relative paths are given to the
# compiler, so that the same source gives the same program in any folder.
compile() {
    repo=${2%%:*} path=${2#*:}
    cd "$1/$repo"
    set -- -I src
    if [ -f dependencies.lock ]; then
        rev=$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' dependencies.lock)
        [ -d "../libs/$rev/src" ] || fail "libs/$rev is not there"
        set -- "$@" -I "../libs/$rev/src"
    fi
    case $path in tests/*) set -- "$@" -I tests ;; esac
    out=../out/$repo/${path%.fsc}
    mkdir -p "$(dirname "$out")"
    # shellcheck disable=SC2086 # FLAGS are words
    ../toolchain/build/ficshc "$@" -I ../toolchain ${FLAGS:--O2 --memory=fast} \
        --mem-warnings-as-errors --mem-strict-static -Wmem-unchecked-alloc "$path" -o "$out"
}

case ${1-} in
compile) compile "$2" "$3" ;;
build)
    src=$(cd "$2" && pwd)
    [ -x "${FICSH_ROOT:?}/build/ficshc" ] || fail "no build/ficshc in $FICSH_ROOT"
    ln -sfn "$(cd "$FICSH_ROOT" && pwd)" "$src/toolchain"
    rm -rf "$src/out"
    rows | awk -F '\t' '$2 == "program" { print $3 }' |
        xargs -P "${JOBS:-$(nproc)}" -n 1 sh "$here/tree.sh" compile "$src" ;;
stage)
    [ $# -ge 4 ] || fail "usage: tree.sh stage SOURCES DISTRIBUTION DESTDIR [PACKAGE...]"
    src=$2 to=$4
    places "$3"
    case $to in /?*) ;; *) fail "DESTDIR must be a full path below /" ;; esac
    shift 4
    [ $# -gt 0 ] || set -- $(rows | cut -f 1 | uniq)
    umask 022
    for package; do
        rows | grep -q "^$package$tab" || fail "tree.tsv has no package $package"
        rows | while IFS=$tab read -r name kind from target; do
            [ "$name" = "$package" ] || continue
            from=$(filled "$from") target=$to$(filled "$target")
            case $target$from in *@*@*) fail "a place is missing: $from $target" ;; esac
            [ ! -e "$target" ] || fail "$target is there already"
            mkdir -p "$(dirname "$target")"
            path=$src/$(printf '%s' "$from" | sed 's,:,/,')
            case $kind in
            program) install -m 755 "$src/out/${from%%:*}/$(printf '%s' "${from#*:}" | sed 's,\.fsc$,,')" "$target" ;;
            file) install -m 644 "$path" "$target" ;;
            text | config) sed "$replace" "$path" >"$target"; chmod 644 "$target" ;;
            link) ln -sr "$to$from" "$target" ;;
            *) fail "unknown kind: $kind" ;;
            esac
        done
    done ;;
list)
    places "$2"
    rows | while IFS=$tab read -r name kind _ target; do
        if [ "$name" = "$3" ]; then printf '%s %s\n' "$kind" "$(filled "$target")"; fi
    done ;;
*) sed -n '2,9s/^# \{0,1\}//p' "$0" >&2; exit 2 ;;
esac
