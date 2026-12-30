#!/bin/sh
# Inspect the opt-in profile without loading a PAM module or changing a stack.
set -eu
src=$1
work=$2
pkg=$src/desktop/packaging
name=lopix-keyring-login
tree=$pkg/tree.sh
dest=$work/stage
mkdir -p "$work"

# A separate stanza must opt in. Even Recommends on a regular binary
# could install the module without an administrator selecting the profile.
awk -v name="$name" '
    /^Package: / { login = ($2 == name) }
    !login && index($0, name) { exit 1 }
    login && $0 == "Build-Profiles: <pkg.lopix.greetd>" { profiles++ }
    END { if (profiles != 1) exit 1 }
' "$pkg/debian/control.in"
test ! -e "$src/out/3/keyring/src/login"
test ! -e "$src/out/4/keyring/src/login"
for distro in arch fedora; do
    if FEDORA_RELEASE=44 sh "$tree" stage "$src" "$distro" "$dest" "$name" 2>/dev/null; then exit 1; fi
    if FEDORA_RELEASE=44 sh "$tree" build-login "$src" "$distro" 2>/dev/null; then exit 1; fi
done
sh "$tree" build-login "$src" debian
sh "$tree" stage "$src" debian "$dest" "$name"
sh "$tree" list debian "$name" | cut -d' ' -f2 | sort >"$work/list"
find "$dest" -type f -printf '/%P\n' | sort | cmp "$work/list" -

helper=$dest/usr/lib/lopix/$name
module=$dest/usr/lib/x86_64-linux-gnu/security/pam_lopix_keyring.so
test "$(stat -c %a "$helper")" = 700
test "$(stat -c %a "$module")" = 644
test "$(wc -l <"$work/list")" = 8
test ! -e "$dest/etc"
test ! -e "$dest/usr/share/pam-configs"
example=$dest/usr/share/doc/$name/examples/pam-greetd-lopix.example
test -s "$dest/usr/share/doc/$name/greetd.md"
for f in LICENSE NOTICE lopix-libs/LICENSE lopix-libs/NOTICE; do
    cmp "$src/keyring/$f" "$dest/usr/share/licenses/$name/$f"
done
awk 'NF && !/^#/ {$1=$1; print}' "$example" >"$work/pam"
cmp "$work/pam" - <<'EOF'
@include login
-auth optional pam_lopix_keyring.so
-session optional pam_lopix_keyring.so
EOF

readelf --dyn-syms --wide "$module" | awk '$5 == "GLOBAL" && $7 != "UND" {print $8}' >"$work/exports"
for fn in authenticate setcred open_session close_session; do
    grep -Fxq "pam_sm_$fn" "$work/exports"
done
test "$(wc -l <"$work/exports")" = 4
awk -F '\t' -v p="$name" '$1 == p && $2 == "needs" {print $4}' "$pkg/debian/depends.tsv" | tr ' ' '\n' >"$work/declared"
for file in "$module" "$helper"; do
    readelf -d "$file" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' >"$work/imports"
    while read -r lib; do grep -Fxq "$lib" "$work/declared"; done <"$work/imports"
    if [ "$file" = "$module" ]; then
        grep -Fxq libpam.so.0 "$work/imports"
        grep -Fxq libcrypto.so.3 "$work/imports"
    else
        grep -Fxq libsystemd.so.0 "$work/imports"
        if grep -Fxq libpam.so.0 "$work/imports"; then exit 1; fi
    fi
done
