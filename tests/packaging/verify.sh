#!/bin/sh
# Checks the packages without a distribution: verify.sh SOURCES
# SOURCES is the folder of packaging/sources.sh, with its programs built.
# Everything runs in Bubblewrap on a private server, nothing is installed.
set -eu
src=$(cd "$1" && pwd)
root=$(cd "$(dirname "$0")/../.." && pwd)
ficsh=$(cd "${FICSH_ROOT:?}" && pwd)
tree=$src/desktop/packaging/tree.sh
fail() { printf 'verify: FAIL: %s\n' "$1" >&2; exit 1; }
pass() { printf 'verify: PASS: %s\n' "$1"; }
work=$(mktemp -d "${TMPDIR:-/var/tmp}/lopix-pkg-verify.XXXXXX")
trap 'rm -rf "$work"' EXIT INT TERM
compile() {
    # shellcheck disable=SC2086 # FLAGS are words
    "$ficsh/build/ficshc" -I "$root/src" -I "$ficsh" --mem-warnings-as-errors --mem-strict-static \
        -Wmem-unchecked-alloc ${FLAGS:--O2 --memory=fast} "$1" -o "$2" || fail "cannot compile $1"
}

mkdir "$work/tests"
compile "$root/tests/package_tree/run.fsc" "$work/tests/tree"
"$work/tests/tree" "$src" || fail "a program or file is in no list"
pass "every program and file of all repositories has its package"

for release in '' 43 46; do
    if FEDORA_RELEASE=$release sh "$tree" stage "$src" fedora "$work/bad" lopix-keyring 2>/dev/null; then
        fail "ambiguous Fedora target selected a crypto library"
    fi
done
for system in arch debian openmandriva; do sh "$tree" stage "$src" "$system" "$work/$system"; done
for release in 44 45; do
    FEDORA_RELEASE=$release sh "$tree" stage "$src" fedora "$work/fedora$release"
done
(cd "$work/arch" && find . -type f -o -type l | sort) >"$work/files"
for system in debian fedora44 fedora45 openmandriva; do
    (cd "$work/$system" && find . -type f -o -type l | sort) | cmp -s "$work/files" - || fail "$system has other files than arch"
done
[ "$(wc -l <"$work/files")" = "$(for p in $(cut -f 1 "$src/desktop/packaging/tree.tsv" | grep '^lopix' | grep -vx lopix-keyring-login | sort -u); do sh "$tree" list arch "$p"; done | wc -l)" ] ||
    fail "the folder and the list differ"
if find "$work/arch" -xtype l | grep .; then fail "a link to nothing"; fi
if find "$work/arch" ! -type l -perm /022 | grep .; then fail "others may write to it"; fi
pass "stage and list agree for arch, debian, fedora and openmandriva"

for system in arch debian fedora44 fedora45 openmandriva; do
    for part in server composite desktop apps larp explorer lopad crisp helix taskmanager keyring keyring-desktop; do
        case $part in
            keyring-desktop) repo=desktop ;;
            larp|explorer|lopad|crisp|helix|taskmanager) repo=apps ;;
            *) repo=$part ;;
        esac
        dest=$work/$system/usr/share/licenses/lopix-$part
        for file in LICENSE NOTICE; do
            cmp "$src/$repo/$file" "$dest/$file" || fail "$system: wrong $part $file"
            case $repo in
                apps|desktop|keyring)
                    rev=$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' "$src/$repo/dependencies.lock")
                    cmp "$src/libs/$rev/$file" "$dest/lopix-libs/$file" || fail "$system: wrong $part library $file" ;;
            esac
        done
    done
done
pass "each package carries its own terms and those of its pinned libraries"

grep -Eq '^keyring [0-9a-f]{40}$' "$src/REVISIONS" || fail "missing keyring revision"
[ -f "$src/keyring/src/login/pam.fsc" ] && [ -f "$src/keyring/src/login/relay.fsc" ] ||
    fail "missing login integration sources"
[ ! -e "$src/keyring/src/main.fsc" ] &&
    [ ! -e "$src/keyring/tests" ] || fail "export includes test-only code"
if grep -E '(/pam_lopix_keyring|/lopix-keyring-login|/org.freedesktop.secrets.service|/lopix-keyring.service)' "$work/files"; then
    fail "the portable tree must not change login or activate a provider"
fi
for system in arch debian fedora44 fedora45 openmandriva; do
    case $system in arch|fedora45) abi=4 ;; *) abi=3 ;; esac
    case $system in fedora*) table=fedora ;; *) table=$system ;; esac
    private=$work/$system/usr/lib/lopix
    for exe in "$private"/* "$work/$system"/usr/bin/*; do
        [ -f "$exe" ] && [ ! -L "$exe" ] || continue
        libs=$(readelf -d "$exe" 2>/dev/null | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p')
        crypto=$(printf '%s\n' "$libs" | grep -E '^lib(crypto|ssl|sodium)\.' || :)
        case ${exe##*/} in
            lopix-keyring|lopix-settings|lopix-shell|lopix-secret-agent) [ -n "$crypto" ] || fail "missing crypto in $exe" ;;
            lopix-keyring-prompt|lopix-locker) [ -z "$crypto" ] || fail "unexpected crypto in $exe" ;;
        esac
        [ -z "$crypto" ] || [ "$crypto" = "libcrypto.so.$abi" ] || fail "wrong ABI in $exe"
        case ${exe##*/} in
            lopix-keyring) pkg=lopix-keyring ;;
            lopix-keyring-prompt|lopix-secret-agent) pkg=lopix-keyring-desktop ;;
            *) continue ;;
        esac
        [ -x "$exe" ] && [ ! -u "$exe" ] && [ ! -g "$exe" ] || fail "wrong mode for $exe"
        awk -F '\t' -v p="$pkg" '$1 == p && $2 == "needs" { print $4 }' \
            "$src/desktop/packaging/$table/depends.tsv" | tr ' ' '\n' |
            sed "s/^libcrypto\.so\.3$/libcrypto.so.$abi/" >"$work/declared"
        for lib in $libs; do
            grep -Fxq "$lib" "$work/declared" || fail "$pkg omits $lib on $system"
        done
    done
done
pass "target crypto ABI, secret service dependencies and package boundaries"
sh "$root/tests/packaging/optional.sh" "$src" "$work/bundle" || fail "optional bundle installation"
pass "bundle defaults, opt-out, upgrade, removal and vault preservation"

if grep -rlaF -e "$HOME/" -e "$root" -e "$src" "$work/arch" ||
    grep -rlaE '@[A-Z]{3,}@' "$work/arch"; then
    fail "a builder path or an unexpanded installation variable remains"
fi
for f in "$work"/arch/usr/bin/* "$work"/arch/usr/lib/lopix/*; do
    if ldd "$f" 2>&1 | grep 'not found'; then fail "a library is missing for $f"; fi
done
pass "no path of the builder, no missing library"

mkdir "$work/again"
for part in server composite desktop apps keyring libs; do cp -R "$src/$part" "$work/again/$part"; done
FICSH_ROOT=$ficsh sh "$tree" build "$work/again"
diff -r "$src/out" "$work/again/out" || fail "another folder gives other programs"
pass "the same source gives the same programs"
sh "$root/tests/packaging/login.sh" "$work/again" "$work/login" || fail "login package boundary"
pass "Arch and Debian login packages, service scope, exports and dependencies"

compile "$root/tests/packaging/smoke.fsc" "$work/tests/smoke"
timeout 150 bwrap --unshare-all --die-with-parent --new-session --clearenv \
    --overlay-src /usr --overlay-src "$work/arch/usr" --ro-overlay /usr --ro-bind /etc /etc \
    --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib64 /lib64 \
    --dev /dev --proc /proc --tmpfs /tmp --perms 1777 --dir /tmp/.X11-unix --dir /tmp/home \
    --setenv PATH /usr/bin:/bin --setenv HOME /tmp/home --setenv LANG C.UTF-8 \
    --setenv DISPLAY :91 --setenv XAUTHORITY /tmp/auth \
    --ro-bind "$work/tests" /tests --chdir /tmp -- dbus-run-session -- /tests/smoke ||
    fail "a program does not run"
pass "all programs run where the package puts them"
