#!/bin/sh
# Inspect native login integration without loading a PAM module or editing a stack.
set -eu
src=$1
work=$2
pkg=$src/desktop/packaging
name=lopix-keyring-login
tree=$pkg/tree.sh
mkdir -p "$work"
test ! -e "$src/out/3/keyring/src/login"
test ! -e "$src/out/4/keyring/src/login"
for distro in fedora openmandriva; do
    if FEDORA_RELEASE=44 sh "$tree" stage "$src" "$distro" "$work/bad" "$name" 2>/dev/null; then exit 1; fi
    if FEDORA_RELEASE=44 sh "$tree" build-login "$src" "$distro" 2>/dev/null; then exit 1; fi
done

# Default installations must not pull in or replace a competing provider.
if grep -F gnome-keyring "$pkg"/*/depends.tsv; then exit 1; fi
# Changing the login is a choice: Arch only names the package.
sed -n '/^package_lopix-desktop()/,/^}/p' "$pkg/arch/PKGBUILD.in" |
    grep -Fq "'lopix-keyring-login: "
if grep -F '"lopix-keyring-login=' "$pkg/arch/PKGBUILD.in"; then exit 1; fi
grep -Fq '"lopix-keyring=$pkgver"' "$pkg/arch/PKGBUILD.keyring.in"
grep -Fq '"lopix-keyring-desktop=$pkgver"' "$pkg/arch/PKGBUILD.in"
grep -Fq 'Recommends: lopix-keyring-desktop =' "$pkg/rpm/lopix.spec.in"
grep -Fq ' lopix-keyring-desktop (= ${binary:Version}),' "$pkg/debian/control.in"
grep -Fq ' ${lopix:Login},' "$pkg/debian/control.in"

for distro in arch debian; do
    dest=$work/$distro
    sh "$tree" build-login "$src" "$distro"
    sh "$tree" stage "$src" "$distro" "$dest" "$name"
    sh "$tree" list "$distro" "$name" | cut -d' ' -f2 | sort >"$work/list"
    find "$dest" -type f -printf '/%P\n' | sort | cmp "$work/list" -
    test ! -e "$dest/etc"
    private=$dest/usr/lib/lopix
    helper=$private/$name
    docs=$dest/usr/share/doc/$name
    case $distro in
        arch)
            abi=4
            module=$dest/usr/lib/security/pam_lopix_keyring.so
            hook=$dest/usr/share/libalpm/hooks/$name.hook
            test -s "$docs/README.md"
            test ! -e "$dest/usr/share/pam-configs"
            test "$(stat -c %a "$private/keyring-enroll")" = 755
            cmp "$pkg/login/enroll.sh" "$private/keyring-enroll"
            cmp "$pkg/login/stock-sddm" "$private/stock-sddm"
            grep -E '^(Operation|Type|Target|When|Exec) =' "$hook" >"$work/trigger"
            cmp "$work/trigger" - <<'TRIGGER'
Operation = Install
Type = Package
Target = sddm
When = PostTransaction
Exec = /usr/lib/lopix/keyring-enroll install sddm
TRIGGER
            ;;
        debian)
            abi=3
            module=$dest/usr/lib/x86_64-linux-gnu/security/pam_lopix_keyring.so
            profile=$dest/usr/share/pam-configs/lopix-greetd
            test -s "$docs/greetd.md"
            test ! -e "$private/keyring-enroll"
            test ! -e "$dest/usr/share/libalpm"
            grep -Fxq 'Default: yes' "$profile"
            grep -Fxq 'Session-Interactive-Only: yes' "$profile"
            awk '/^[[:space:]]/ {$1=$1; print}' "$profile" >"$work/hooks"
            cmp "$work/hooks" - <<'PROFILE'
[success=ignore default=1] pam_succeed_if.so quiet service = greetd
optional pam_lopix_keyring.so
[success=ignore default=1] pam_succeed_if.so quiet service = greetd
optional pam_lopix_keyring.so
PROFILE
            ;;
    esac
    test "$(stat -c %a "$helper")" = 700
    test "$(stat -c %a "$module")" = 644
    for f in LICENSE NOTICE lopix-libs/LICENSE lopix-libs/NOTICE; do
        cmp "$src/keyring/$f" "$dest/usr/share/licenses/$name/$f"
    done
    readelf --dyn-syms --wide "$module" | awk '$5 == "GLOBAL" && $7 != "UND" {print $8}' >"$work/exports"
    for fn in authenticate setcred open_session close_session; do
        grep -Fxq "pam_sm_$fn" "$work/exports"
    done
    test "$(wc -l <"$work/exports")" = 4
    awk -F '\t' -v p="$name" '$1 == p && $2 == "needs" {print $4}' "$pkg/$distro/depends.tsv" | tr ' ' '\n' >"$work/declared"
    for file in "$module" "$helper"; do
        readelf -d "$file" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' >"$work/imports"
        while read -r lib; do grep -Fxq "$lib" "$work/declared"; done <"$work/imports"
        if [ "$file" = "$module" ]; then
            grep -Fxq libpam.so.0 "$work/imports"
            grep -Fxq "libcrypto.so.$abi" "$work/imports"
        else
            grep -Fxq libsystemd.so.0 "$work/imports"
            if grep -Fxq libpam.so.0 "$work/imports"; then exit 1; fi
        fi
    done
done

# Exercise package transitions with fake enrollment tools. Only the install
# actions for a newly installed Arch package may call the SDDM installer.
mkdir -p "$work/mock/usr/lib/lopix" "$work/mock/usr/bin"
cat >"$work/mock/usr/lib/lopix/keyring-enroll" <<'MOCK'
#!/bin/sh
printf '%s\n' "$*"
MOCK
chmod 755 "$work/mock/usr/lib/lopix/keyring-enroll"
cp "$work/mock/usr/lib/lopix/keyring-enroll" "$work/mock/usr/bin/pam-auth-update"
timeout 10 bwrap --unshare-all --die-with-parent --new-session --clearenv \
    --overlay-src /usr --overlay-src "$work/mock/usr" --ro-overlay /usr \
    --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib64 /lib64 \
    --dev /dev --proc /proc --ro-bind "$pkg" /pkg --setenv PATH /usr/bin \
    -- sh -eu -c '
        . /pkg/arch/lopix-keyring-login.install
        post_install 1
        if command -v post_upgrade >/dev/null; then post_upgrade 2 1; fi
        pre_remove 2
        sh /pkg/debian/lopix-keyring-login.postinst configure
        sh /pkg/debian/lopix-keyring-login.prerm upgrade 2
        sh /pkg/debian/lopix-keyring-login.postinst configure 1
        sh /pkg/debian/lopix-keyring-login.prerm remove
    ' >"$work/actions"
cmp "$work/actions" - <<'ACTIONS'
install sddm
remove sddm
--package
--package
--package --remove lopix-greetd
ACTIONS
