#!/bin/sh
# The fake executables below are the only package manager, key and network
# commands on PATH. All absolute output paths point into the fixture.
set -eu
root=$(cd "$(dirname "$0")/../.." && pwd)
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
cd "$temp"
mkdir bin packages etc etc/apt etc/apt/sources.list.d etc/yum.repos.d
sed -e "s|/etc/|$temp/etc/|g" -e "s|/tmp/files|$temp/files|g" "$root/packaging/native.sh" >native.sh
for tool in awk cat chmod cp cut jq mktemp sed sort; do ln -s "$(command -v "$tool")" "bin/$tool"; done
cat >bin/fake <<'FAKE'
#!/bin/sh
set -eu
name=${0##*/}
echo "$name $*" >>"$TMPDIR/commands"
case $name:$1 in
    curl:*)
        case $6 in
            status) cp "$TMPDIR/status" "$6"; echo "${STATUS_CODE:-200}" ;;
            *) echo "fixture" >"$6" ;;
        esac ;;
    gpg:*) printf 'pub:\nfpr:::::::::988C74078FD8E2F0F6A646C8742AF6C57775B9AE:\n' ;;
    pacman:-Qp|rpm:-qp) cat "$TMPDIR/build" ;;
    pacman:-Q|rpm:-q|dpkg-query:*) cat "$TMPDIR/installed" ;;
    dpkg-deb:-f)
        case $3 in
            Package) cut -d' ' -f1 "$2" ;;
            Version) cut -d' ' -f2 "$2" ;;
        esac ;;
    pacman:-Qlq|rpm:-ql|dpkg:-L) echo /usr/bin/fixture ;;
esac
FAKE
chmod +x bin/fake
for tool in apt-get curl createrepo_c dnf dpkg dpkg-deb dpkg-query dpkg-scanpackages gpg install pacman pacman-key repo-add rpm; do
    ln -s fake "bin/$tool"
done
execute() {
    TMPDIR=$temp PATH=$temp/bin LOPIX_UPGRADE=1 LOPIX_VERSION=1.2.0 \
        /bin/sh native.sh "$1" "$temp/packages" desktop >log 2>&1
}
reject() {
    if execute "$1"; then echo "unexpected success for $1"; exit 1; fi
    grep -Fq "$2" log || { cat log; exit 1; }
}
for target in arch ubuntu2404 debian13 fedora44 openmandriva-rome; do
    case $target in
        arch) extension=pkg.tar.zst remove='pacman -Rc' repo=repo-add ;;
        debian*|ubuntu*) extension=deb remove='apt-get purge' repo=dpkg-scanpackages ;;
        *) extension=rpm remove='dnf remove' repo=createrepo_c ;;
    esac
    rm -f packages/* commands files
    names='lopix lopix-desktop'
    [ "$target" = ubuntu2404 ] || names="$names lopix-keyring-desktop"
    : >build
    for package in $names; do
        echo "$package 1.2.0-1" >"packages/$package.$extension"
        cat "packages/$package.$extension" >>build
    done
    cp build installed
    printf '{"targets":{"%s":{"products":{"desktop":"v1.1.0","server":"v1","apps":"v1","composite":"v1"}}}}\n' "$target" >status
    if [ "$target" != ubuntu2404 ]; then
        reject "$target" 'no keyring'
        sed -i 's/"server"/"keyring":"v1","server"/' status
    fi
    STATUS_CODE=403 reject "$target" 'HTTP 403'
    execute "$target" || { cat log; exit 1; }
    grep -q 'Testing upgrade from v1.1.0' log
    grep -q "^$repo " commands
    grep -q "^$remove " commands
    if [ "$extension" = rpm ]; then [ "$(grep -c '^dnf .* install -y lopix-1.2.0-1 ' commands)" = 2 ]; fi
    grep -q /usr/bin/fixture files
    sed -i 's/1.2.0/1.1.0/g' installed
    reject "$target" 'installed versions differ'
    sed -i 's/"server"/"missing"/' status
    reject "$target" 'no server'
    echo "passed candidate, upgrade, removal and unavailable dependencies on $target"
done
if sh native.sh names ubuntu2404 keyring 2>/dev/null; then exit 1; fi
[ "$(sh native.sh needs debian13 keyring)" = desktop ]
[ -z "$(sh native.sh needs fedora45 keyring)" ]
