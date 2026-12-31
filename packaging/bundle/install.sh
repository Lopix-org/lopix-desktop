#!/bin/bash
# Installs Lopix with all its apps and Celest from this folder, for trying it out.
#   sudo bash install.sh [--keyring|--no-keyring]
# Your present desktop stays as it is: Lopix is one more choice at the login screen.
# Nothing is copied before everything that it needs is there.
#   sudo lopix-uninstall      takes all of it away again
# LOPIX_ROOT is the root folder of a test. Nothing outside of it is touched then.
set -euo pipefail
export LC_ALL=C
umask 022
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=${LOPIX_ROOT:-}
state=$root/var/lib/lopix-bundle
say() { printf '\n\033[1m%s\033[0m\n' "$*"; }
stop() { printf '\n\033[1;31mStopped: %s\033[0m\n' "$*" >&2; exit 1; }

[ -n "$root" ] || [ "$(id -u)" = 0 ] || exec sudo bash "${BASH_SOURCE[0]}" "$@"
[ "$(uname -m)" = x86_64 ] || stop "this build is for 64-bit Intel and AMD computers, and this one is $(uname -m)"
[ -d "$root/run/systemd/system" ] || stop "Lopix needs systemd, which does not run here"

. "$root/etc/os-release"
system=
for id in ${ID:-} ${ID_LIKE:-}; do
    case $id in
    arch) system=arch ;;
    debian | ubuntu) system=debian ;;
    fedora) system=fedora ;;
    openmandriva) system=openmandriva ;;
    *) continue ;;
    esac
    break
done
[ -n "$system" ] || stop "${PRETTY_NAME:-this system} is not based on Arch, Debian, Fedora or OpenMandriva"
overlay=$system
if [ "$system" = fedora ]; then
    case ${VERSION_ID:-} in
        44|45) overlay=fedora$VERSION_ID ;;
        *) stop "this bundle supports Fedora 44 and 45" ;;
    esac
fi
# Include the provider on fresh installs. Keep the previous selection on upgrades.
keyring=yes
case "$#:${1:-}" in
    0:) if [ -f "$state/files" ] && ! grep -Fxq /usr/lib/lopix/lopix-keyring "$state/files"; then keyring=no; fi ;;
    1:--keyring) ;;
    1:--no-keyring) keyring=no ;;
    *) stop "usage: install.sh [--keyring|--no-keyring]" ;;
esac
say "Lopix $(cat "$here/VERSION") on ${PRETTY_NAME:-$system}"

work=$(mktemp -d /var/tmp/lopix-install.XXXXXX)
trap 'rm -rf "$work"' EXIT
(cd "$here" && sha256sum --check --quiet SHA256SUMS) || stop "a file in this folder is damaged. Copy the zip again"
tar -xzf "$here/lopix.tar.gz" -C "$work"
tree=$work/tree
cp -a "$work/$overlay/." "$tree/"
if [ "$keyring" = yes ]; then cp -a "$work/optional/$overlay/." "$tree/"; fi

# ---- Nothing of others is in the way -------------------------------------------
(cd "$tree" && find . \( -type f -o -type l \) | sed 's/^\.//' | sort) >"$work/files"
old=$state/files
for path in /opt/lopix /usr/share/xsessions/lopix.desktop; do
    [ ! -e "$root$path" ] || stop "$path is from an older install by hand. Remove it first"
done
strange=$(while IFS= read -r path; do
    { [ -e "$root$path" ] || [ -L "$root$path" ]; } || continue
    [ "$path" != /etc/pam.d/lopix-locker ] || continue
    [ -f "$old" ] && grep -qxF -- "$path" "$old" || printf '%s\n' "$path"
done <"$work/files")
[ -z "$strange" ] || stop "these files are here already and are not from this installer:
$strange"

# ---- What Lopix needs from the system ----------------------------------------
list() { awk -F '\t' -v k="$1" -v opt="$keyring" '!/^#/ && $1 != "lopix-keyring-login" && $2 == k && (opt == "yes" || $1 !~ /^lopix-keyring/) { print $3 }' "$here/depends/$system.tsv" | sort -u; }
mapfile -t needs < <(list needs; sed -n "s/^$system\t//p" "$here/depends/web.tsv" | tr ' ' '\n')
mapfile -t wants < <(list wants)
[ -z "$root" ] || needs=() wants=() system=test
there() {
    case $system in
    arch) pacman -T "$1" >/dev/null 2>&1 ;;
    debian) dpkg-query -W -f '${Status}' "$1" 2>/dev/null | grep -q 'ok installed' ;;
    fedora | openmandriva) rpm -q --whatprovides "$1" >/dev/null 2>&1 ;;
    esac
}
offered() {
    case $system in
    debian) apt-cache show "$1" >/dev/null 2>&1 ;;
    *) true ;;
    esac
}
# Prints the name to install, or nothing when it is there. "a | b": either will do.
missing() {
    local one first=
    for one in ${1//|/ }; do there "$one" && return; done
    for one in ${1//|/ }; do [ -n "$first" ] || ! offered "$one" || first=$one; done
    set -- ${1//|/ }
    printf '%s\n' "${first:-$1}"
}
# None of these ever removes a package that is installed.
get() {
    case $system in
    arch) pacman -S --needed --noconfirm "$@" ;;
    debian) DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends --no-remove "$@" ;;
    fedora | openmandriva) dnf install -y "$@" ;;
    esac
}
say "Looking for what is missing"
[ "$system" != debian ] || apt-get update || echo "The package lists could not be refreshed. Going on with those that are here."
must=() may=()
for name in "${needs[@]}"; do [ -z "$name" ] || { n=$(missing "$name"); [ -z "$n" ] || must+=("$n"); }; done
for name in "${wants[@]}"; do n=$(missing "$name"); [ -z "$n" ] || may+=("$n"); done
if [ ${#must[@]} -gt 0 ]; then
    echo "Needed: ${must[*]}"
    if ! get "${must[@]}"; then
        [ "$system" = arch ] || stop "these packages could not be installed: ${must[*]}"
        echo
        echo "The package lists of this computer are probably old. On Arch that needs a full update"
        echo "first (pacman -Syu), which also updates your other programs."
        read -r -p "Update everything now? [y/N] " answer </dev/tty || answer=
        case $answer in
        y | Y | yes) pacman -Syu --needed "${must[@]}" </dev/tty || stop "the update did not work" ;;
        *) stop "nothing was changed. Update the system, then run this again" ;;
        esac
    fi
fi
# Each on its own: one that is refused, such as power modes beside TLP, stops nothing.
left=()
for name in "${may[@]}"; do
    echo "Useful: $name"
    get "$name" >"$work/log" 2>&1 || left+=("$name")
done

# ---- Every program finds its libraries -----------------------------------------
say "Checking that every program can start here"
bad=0
while IFS= read -r -d '' file; do
    [ "$(head -c 4 "$file" | tail -c 3)" = ELF ] || continue
    if out=$(ldd "$file" 2>&1 | grep -E 'not found'); then
        bad=1
        printf '%s\n%s\n' "${file#"$tree"}" "$out"
    fi
done < <(find "$tree/usr/bin" "$tree/usr/lib/lopix" "$tree/opt/lopix-celest" -type f -perm /111 -print0 2>/dev/null)
[ $bad = 0 ] || stop "the libraries above are missing or too old. Lopix was not installed"

# ---- Copying ---------------------------------------------------------------------
# Before the first file changes. A copy that breaks off leaves new and old programs mixed.
declare -A size=()
for part in "$tree"/*; do
    place=$root/${part##*/}
    [ -d "$place" ] || place=$root/
    read -r free disk < <(df -k --output=avail,target -- "$place" | tail -n 1)
    size[$disk]=$((${size[$disk]:-0} + $(du -sk "$part" | cut -f 1)))
    [ "$free" -gt $((${size[$disk]} + 10240)) ] ||
        stop "there is too little room on $disk: $((free / 1024)) MB. Nothing was copied. Make room and run this again"
done

say "Installing"
mkdir -p "$state"
# Before the first file, so that lopix-uninstall can also clear away half an install.
[ ! -f "$old" ] || cp "$old" "$work/before"
touch "$work/before"
sort -u "$work/before" "$work/files" >"$state/files.new"
mv "$state/files.new" "$old"
# An administrator may have changed it. What we put there is kept beside the list, so that
# lopix-uninstall can tell.
pam=/etc/pam.d/lopix-locker
if [ ! -f "$root$pam" ] || cmp -s "$tree$pam" "$root$pam"; then cp "$tree$pam" "$state/lopix-locker"; fi
[ ! -f "$root$pam" ] || rm "$tree$pam"
# New files take the place of old ones, so a Lopix that runs now goes on until you log out.
copy() {
    tar -cf - -C "$tree" --owner=0 --group=0 --no-recursion "$@" |
        tar -xf - -C "$root/" --unlink-first --same-permissions ||
        stop "not everything could be copied. Run this again before you log in to Lopix, or take it away with: sudo lopix-uninstall"
}
# First what can take the rest away again.
copy ./usr/bin/lopix-uninstall ./usr/lib/lopix/lopix-dns-remove
copy --files-from <(cd "$tree" && find . \( -type f -o -type l \))
comm -23 "$work/before" "$work/files" | while IFS= read -r path; do rm -f -- "$root$path"; done
cp "$work/files" "$state/files.new"
mv "$state/files.new" "$old"
cp "$here/VERSION" "$state/version"
cp "$here/REVISIONS" "$state/REVISIONS"
[ -z "$root" ] || exit 0

if command -v restorecon >/dev/null; then restorecon -F -T0 -f "$old" >/dev/null 2>&1 || restorecon -F -f "$old" >/dev/null 2>&1 || true; fi
if command -v gtk-update-icon-cache >/dev/null; then gtk-update-icon-cache -qtf /usr/share/icons/hicolor || true; fi
if command -v update-desktop-database >/dev/null; then update-desktop-database -q /usr/share/applications || true; fi
udevadm control --reload 2>/dev/null || true
systemctl reload dbus-broker.service 2>/dev/null || systemctl reload dbus.service 2>/dev/null || true
systemctl daemon-reload || true
systemctl try-restart lopix-dns.service || true

say "Lopix is installed"
[ ${#left[@]} = 0 ] || printf 'Not installed, and only a part of Lopix misses it: %s\n' "${left[*]}"
[ -d "/usr/lib/modules/$(uname -r)" ] || [ -d "/lib/modules/$(uname -r)" ] ||
    printf '\033[1mRestart the computer first: the update brought a new kernel.\033[0m\n'
manager=$(basename "$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)" .service)
if [ -n "$manager" ] && [ "$manager" != display-manager ]; then
    echo "Log out. At the login screen ($manager) choose \"Lopix Desktop\" in the list of sessions, and log in."
else
    echo "There is no login screen here. Log in on a text console and type: lopix-session-launcher"
fi
echo "Your other desktop is still in that list. To take Lopix away: sudo lopix-uninstall"
