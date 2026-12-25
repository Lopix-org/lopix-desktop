#!/bin/sh
# setup.sh VMDIR PKGDIR SERVER_ARCHIVE PASSWORD: put the packages into the
# guest the way docs/packaging.md says, by running the block there, and add
# the user of the walk and its app. Everything else is what a user gets.
set -eu
vm=$1 pkg=$2 server=$3 password=$4
run() { "$vm/vm.sh" ssh "$@"; }
run 'rm -rf pkg && mkdir pkg'
tar -cf - -C "$pkg" --exclude=stage . | run 'tar -xf - -C pkg'
run "cat >pkg/$(basename "$server")" <"$server"
sed -n '/^```sh install$/,/^```$/p' docs/packaging.md | sed '1d;$d' | run 'cat >pkg/install.sh'
run 'cd pkg && sha256sum -c --quiet SHA256SUMS && sudo sh -e install.sh >install.log 2>&1 || { tail -n 20 install.log; exit 1; }'
printf 'walker:%s\n' "$password" | run 'sudo pacman -S --noconfirm --needed mousepad >/dev/null 2>&1
    id walker >/dev/null 2>&1 || sudo useradd -m -u 1001 -c "Walker Test" walker
    sudo chpasswd
    # Of the cloud image: waits for a time server before the greeter comes.
    sudo systemctl disable --quiet systemd-time-wait-sync
    ldd /opt/lopix/bin/* /usr/bin/lopix-server | grep "not found" && exit 1
    nohup sudo systemctl reboot >/dev/null 2>&1 &'
