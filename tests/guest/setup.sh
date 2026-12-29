#!/bin/sh
# setup.sh VMDIR RECIPE PASSWORD: build the Arch packages in the guest from
# RECIPE (the folder arch/ of packaging/sources.sh), install them, let greetd
# start Lopix and add the user of the walk.
set -eu
vm=$1 recipe=$2 password=$3
run() { "$vm/vm.sh" ssh "$@"; }
run 'rm -rf pkg && mkdir pkg'
tar -cf - -C "$recipe" . | run 'tar -xf - -C pkg'
run 'set -e; exec 3>&1 >setup.log 2>&1; trap "[ \$? = 0 ] || tail -n 20 setup.log >&3" EXIT
    # -u, because Arch has no partial upgrades.
    sudo pacman -Syu --noconfirm --needed base-devel
    (cd pkg && makepkg -f && sha256sum *.pkg.tar.zst)
    sudo pacman -U --noconfirm --needed pkg/lopix-*.pkg.tar.zst
    # The parts of a usual desktop computer, an app for the walk, a login.
    sudo pacman -S --noconfirm --needed bluez networkmanager pipewire pipewire-audio polkit \
        power-profiles-daemon udisks2 upower wireplumber xdg-desktop-portal-gtk gnome-keyring \
        mousepad greetd greetd-agreety
    sudo install -m 644 /usr/share/doc/lopix-desktop/greetd.conf.example /etc/greetd/config.toml
    sudo install -m 644 /usr/share/doc/lopix-desktop/pam-greetd-keyring.example /etc/pam.d/greetd
    sudo systemctl enable greetd'
printf 'walker:%s\n' "$password" | run 'id walker >/dev/null 2>&1 || sudo useradd -m -u 1001 -c "Walker Test" walker
    sudo chpasswd
    # Of the cloud image: waits for a time server before the greeter comes.
    sudo systemctl disable --quiet systemd-time-wait-sync
    ldd /usr/lib/lopix/* /usr/bin/lopix-server /usr/bin/lopix-larp /usr/bin/lopix-explorer /usr/bin/lopix-lopad | grep "not found" && exit 1
    nohup sudo systemctl reboot >/dev/null 2>&1 &'
