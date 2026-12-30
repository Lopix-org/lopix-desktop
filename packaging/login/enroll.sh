#!/bin/sh
# SPDX-License-Identifier: MIT
# Arch SDDM has no service-specific PAM drop-in directory. Only manage a
# known vendor policy, or that exact policy with our two optional hooks.
set -eu
PATH=/usr/bin
export PATH
umask 077
test "$#" = 2 && test "$2" = sddm || exit 2
case "$1" in install|remove) ;; *) exit 2 ;; esac
test "$(id -u)" = 0 || exit 1
file=/etc/pam.d/sddm
test -e "$file" || exit 0

skip() {
    echo 'Lopix Keyring left the local SDDM policy unchanged. Manual unlock is available.' >&2
    exit 0
}
safe() {
    test -d /etc && test -d /etc/pam.d && test -f "$file" &&
        test "$(stat -c %u:%g:%a /etc)" = 0:0:755 &&
        test "$(stat -c %u:%g:%a /etc/pam.d)" = 0:0:755 &&
        test "$(stat -c %u:%g:%a:%h "$file")" = 0:0:644:1
}
digest() {
    result=$(sha256sum < "$1") || return 1
    printf '%s\n' "${result%% *}"
}
hooks() {
    cat <<'PAM'

# Lopix Keyring password-login unlock
-auth       optional    pam_lopix_keyring.so
-session    optional    pam_lopix_keyring.so
PAM
}

safe || skip
read -r stock bytes < /usr/lib/lopix/stock-sddm
original=$(digest "$file")
if test "$1" = remove && test "$original" = "$stock"; then exit 0; fi
# A replacement lives beside the original so a failed write cannot leave
# PAM reading a partial file. Retain the file mode, ownership and labels.
tmp=$(mktemp /etc/pam.d/.lopix-sddm.XXXXXXXX)
trap 'rm -f -- "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
cp --preserve=all -- "$file" "$tmp"
truncate -s "$bytes" "$tmp"
test "$(digest "$tmp")" = "$stock" || skip
hooks >> "$tmp"
enrolled=$(digest "$tmp")
if test "$1" = install; then
    if test "$original" = "$enrolled"; then exit 0; fi
    test "$original" = "$stock" || skip
else
    test "$original" = "$enrolled" || skip
    truncate -s "$bytes" "$tmp"
    test "$(digest "$tmp")" = "$stock" || exit 1
fi
safe && test "$(digest "$file")" = "$original" || skip
mv -fT -- "$tmp" "$file"
