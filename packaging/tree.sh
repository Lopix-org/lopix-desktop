#!/bin/sh
# The files of the packages, from packaging/tree.tsv. See docs/packaging.md.
#   tree.sh build SOURCES [DISTRIBUTION]            default builds both crypto ABIs
#   tree.sh build-login SOURCES arch|debian         native login package
#   tree.sh stage SOURCES DISTRIBUTION DESTDIR [PACKAGE...]
#   tree.sh list DISTRIBUTION PACKAGE               one line per file: kind path
# SOURCES holds server, composite, desktop, apps, keyring and libs/REVISION, or the
# parts of one product, as packaging/sources.sh lays them out. build needs FICSH_ROOT, the folder with
# build/ficshc and std. FLAGS and JOBS are optional.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
tab=$(printf '\t')
fail() { printf 'tree: %s\n' "$1" >&2; exit 1; }
# Keep login integration out of the portable tree. Native recipes select it explicitly.
login=0
system=
rows() {
    awk -F '\t' -v login="$login" -v distro="$system" '
        !/^#/ && NF && ($1 == "lopix-keyring-login") == login && (!$5 || $5 == distro) {
            print $1 FS $2 FS $3 FS $4
        }' "$here/tree.tsv"
}
select_login() {
    case $system in
        arch|debian) login=1 ;;
        *) fail "login integration only supports Arch and Debian 13" ;;
    esac
}

# Sets the places of one distribution and `replace`, which fills them in.
places() {
    [ -f "$here/$1/places" ] || fail "no such distribution: $1"
    replace=$(sed -n 's|^\([A-Z]*\)=\(.*\)$|s,@\1@,\2,g|p' "$here/$1/places")
}
filled() { printf '%s\n' "$1" | sed "$replace"; }

# Select before compiling. Fedora changed ABI between supported releases.
abi_for() {
    case $1 in
        arch) echo 4 ;;
        debian|openmandriva) echo 3 ;;
        fedora) case ${FEDORA_RELEASE:-} in
            44) echo 3 ;;
            45) echo 4 ;;
            *) fail "choose FEDORA_RELEASE=44 or 45" ;;
        esac ;;
        *) fail "no such distribution: $1" ;;
    esac
}

# One program: PROGRAM is repository:path. Only relative paths are given to the
# compiler, so that the same source gives the same program in any folder.
compile() {
    abi=$2 repo=${3%%:*} path=${3#*:} kind=$4
    cd "$1/$repo"
    set -- -I src
    if [ "$kind" = module ]; then set -- "$@" --shared; fi
    if [ -f dependencies.lock ]; then
        rev=$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' dependencies.lock)
        [ -d "../out/$abi/libs/$rev/src" ] || fail "libs/$rev is not there"
        set -- "$@" -I "../out/$abi/libs/$rev/src"
    fi
    case $path in tests/*) set -- "$@" -I tests ;; esac
    out=../out/$abi/$repo/${path%.fsc}
    mkdir -p "$(dirname "$out")"
    # shellcheck disable=SC2086 # FLAGS are words
    ../toolchain/build/ficshc "$@" -I ../toolchain ${FLAGS:--O2 --memory=fast} \
        --mem-warnings-as-errors --mem-strict-static -Wmem-unchecked-alloc "$path" -o "$out"
}

case ${1-} in
compile) compile "$2" "$3" "$4" "$5" ;;
build|build-login)
    src=$(cd "$2" && pwd)
    [ -x "${FICSH_ROOT:?}/build/ficshc" ] || fail "no build/ficshc in $FICSH_ROOT"
    ln -sfn "$(cd "$FICSH_ROOT" && pwd)" "$src/toolchain"
    abis='3 4'
    if [ $# -gt 2 ]; then abis=$(abi_for "$3"); fi
    if [ "$1" = build-login ]; then
        system=${3:-}
        select_login
    else
        rm -rf "$src/out"
    fi
    for abi in $abis; do
        out=$src/out/$abi
        mkdir -p "$out"
        rm -rf "$out/libs"
        cp -R "$src/libs" "$out/libs"
        # Change only the reviewed extern declarations in a private build copy.
        if [ "$abi" = 4 ]; then
            find "$out/libs" -path '*/src/lopix/service/secret_*.fsc' -exec \
                sed -i 's/^extern "libcrypto\.so\.3"/extern "libcrypto.so.4"/' {} +
        fi
        rows | awk -F '\t' '$2 == "program" || $2 == "root-program" || $2 == "module" { print $3, $2 }' |
            while read -r program kind; do # the source of one product holds only its own parts
                if [ -d "$src/${program%%:*}/src" ]; then printf '%s %s\n' "$program" "$kind"; fi
            done |
            xargs -r -P "${JOBS:-$(nproc)}" -n 2 sh "$here/tree.sh" compile "$src" "$abi"
        rm -rf "$out/libs"
    done ;;
stage)
    [ $# -ge 4 ] || fail "usage: tree.sh stage SOURCES DISTRIBUTION DESTDIR [PACKAGE...]"
    src=$2 system=$3 to=$4
    abi=$(abi_for "$3")
    [ -d "$src/out/$abi" ] || fail "build for $3 (libcrypto.so.$abi) before staging"
    places "$3"
    case $to in /?*) ;; *) fail "DESTDIR must be a full path below /" ;; esac
    shift 4
    [ $# -gt 0 ] || set -- $(rows | awk '!seen[$1]++ { print $1 }')
    umask 022
    for package; do
        login=0
        if [ "$package" = lopix-keyring-login ]; then select_login; fi
        rows | grep -q "^$package$tab" || fail "tree.tsv has no package $package"
        rows | while IFS=$tab read -r name kind from target; do
            [ "$name" = "$package" ] || continue
            from=$(filled "$from") target=$to$(filled "$target")
            case $target$from in *@*@*) fail "a place is missing: $from $target" ;; esac
            [ ! -e "$target" ] || fail "$target is there already"
            mkdir -p "$(dirname "$target")"
            path=$src/$(printf '%s' "$from" | sed 's,:,/,')
            case $kind in
            program|root-program|module)
                case $kind in program) mode=755 ;; root-program) mode=700 ;; module) mode=644 ;; esac
                source=${from#*:}
                install -m "$mode" "$src/out/$abi/${from%%:*}/${source%.fsc}" "$target" ;;
            file) install -m 644 "$path" "$target" ;;
            script) install -m 755 "$path" "$target" ;;
            text | config) sed "$replace" "$path" >"$target"; chmod 644 "$target" ;;
            link) ln -sr "$to$from" "$target" ;;
            *) fail "unknown kind: $kind" ;;
            esac
        done
    done ;;
list)
    places "$2"
    system=$2
    if [ "$3" = lopix-keyring-login ]; then select_login; fi
    rows | while IFS=$tab read -r name kind _ target; do
        if [ "$name" = "$3" ]; then printf '%s %s\n' "$kind" "$(filled "$target")"; fi
    done ;;
*) sed -n '2,10s/^# \{0,1\}//p' "$0" >&2; exit 2 ;;
esac
