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

for system in arch debian fedora; do sh "$tree" stage "$src" "$system" "$work/$system"; done
(cd "$work/arch" && find . -type f -o -type l | sort) >"$work/files"
for system in debian fedora; do
    (cd "$work/$system" && find . -type f -o -type l | sort) | cmp -s "$work/files" - || fail "$system has other files than arch"
done
[ "$(wc -l <"$work/files")" = "$(for p in $(cut -f 1 "$src/desktop/packaging/tree.tsv" | grep '^lopix' | sort -u); do sh "$tree" list arch "$p"; done | wc -l)" ] ||
    fail "the folder and the list differ"
if find "$work/arch" -xtype l | grep .; then fail "a link to nothing"; fi
if find "$work/arch" ! -type l -perm /022 | grep .; then fail "others may write to it"; fi
pass "stage and list agree for arch, debian and fedora"

for system in arch debian fedora; do
    for part in server composite desktop apps; do
        dest=$work/$system/usr/share/licenses/lopix-$part
        for file in LICENSE NOTICE; do
            cmp "$src/$part/$file" "$dest/$file" || fail "$system: wrong $part $file"
            case $part in
                apps|desktop)
                    rev=$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' "$src/$part/dependencies.lock")
                    cmp "$src/libs/$rev/$file" "$dest/lopix-libs/$file" || fail "$system: wrong $part library $file" ;;
            esac
        done
    done
done
pass "each package carries its own terms and those of its pinned libraries"

if grep -rlaF -e "$HOME/" -e "$root" -e "$src" "$work/arch" ||
    grep -rlaE '@[A-Z]{3,}@' "$work/arch"; then
    fail "a builder path or an unexpanded installation variable remains"
fi
for f in "$work"/arch/usr/bin/* "$work"/arch/usr/lib/lopix/*; do
    if ldd "$f" 2>&1 | grep 'not found'; then fail "a library is missing for $f"; fi
done
pass "no path of the builder, no missing library"

mkdir "$work/again"
for part in server composite desktop apps libs; do cp -R "$src/$part" "$work/again/$part"; done
FICSH_ROOT=$ficsh sh "$tree" build "$work/again"
diff -r "$src/out" "$work/again/out" || fail "another folder gives other programs"
pass "the same source gives the same programs"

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
