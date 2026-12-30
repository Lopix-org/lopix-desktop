#!/bin/sh
# Check the actual bundle install, upgrade and removal scripts in a private
# mount and network namespace. This miniature bundle needs no Web engine.
set -eu
src=$1
fixture=$2
pkg=$src/desktop/packaging
mkdir -p "$fixture/tree/usr/bin" "$fixture/tree/usr/lib/lopix" \
    "$fixture/tree/etc/pam.d" "$fixture/depends" "$fixture/fedora45"
install -m 755 "$pkg/bundle/lopix-uninstall" "$fixture/tree/usr/bin/"
install -m 755 "$pkg/bundle/install.sh" "$fixture/"
cp "$pkg/fedora/depends.tsv" "$fixture/depends/fedora.tsv"
cp "$pkg/bundle/web.tsv" "$fixture/depends/web.tsv"
cp "$src/REVISIONS" "$src/desktop/VERSION" "$fixture/"
: >"$fixture/tree/usr/lib/lopix/lopix-dns-remove"
: >"$fixture/tree/etc/pam.d/lopix-locker"
FEDORA_RELEASE=45 sh "$pkg/tree.sh" stage "$src" fedora "$fixture/optional/fedora45" \
    lopix-keyring lopix-keyring-desktop
(
    cd "$fixture"
    tar -czf lopix.tar.gz tree fedora45 optional
    sha256sum lopix.tar.gz >SHA256SUMS
)
timeout 45 bwrap --die-with-parent --new-session --unshare-all --clearenv \
    --ro-bind /usr /usr --ro-bind /etc /etc --symlink usr/bin /bin --symlink usr/lib /lib \
    --symlink usr/lib64 /lib64 --dev /dev --proc /proc --tmpfs /tmp --tmpfs /var/tmp \
    --ro-bind "$fixture" /suite --chdir /tmp --setenv PATH /usr/bin --setenv LOPIX_ROOT /tmp/root \
    -- sh -eu -c '
        cd /tmp
        mkdir -p root/etc root/run/systemd/system root/home/test/.local/share/lopix/keyring
        printf "ID=fedora\nVERSION_ID=46\n" >root/etc/os-release
        if bash /suite/install.sh --keyring 2>/dev/null; then exit 1; fi
        printf "ID=fedora\nVERSION_ID=45\n" >root/etc/os-release
        printf "fixture\n" >root/home/test/.local/share/lopix/keyring/vault.v1
        private=root/usr/lib/lopix
        bash /suite/install.sh >/dev/null
        test -x "$private/lopix-keyring"
        test ! -e "$private/lopix-keyring-login"
        bash /suite/install.sh --no-keyring >/dev/null
        test ! -e "$private/lopix-keyring"
        bash /suite/install.sh >/dev/null
        test ! -e "$private/lopix-keyring"
        bash /suite/install.sh --keyring >/dev/null
        test -x "$private/lopix-keyring"
        test -x "$private/lopix-keyring-prompt"
        test -x "$private/lopix-secret-agent"
        bash /suite/install.sh >/dev/null
        test -x "$private/lopix-keyring"
        bash root/usr/bin/lopix-uninstall >/dev/null
        test ! -e "$private/lopix-keyring"
        test ! -e "$private/lopix-keyring-prompt"
        test ! -e "$private/lopix-secret-agent"
        grep -Fxq fixture root/home/test/.local/share/lopix/keyring/vault.v1
    '
