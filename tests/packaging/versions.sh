#!/bin/sh
# Run without the compiler or sibling checkouts. Exercise native comparators
# where available and always check the exact strings fed to the recipes.
set -eu
cd "$(dirname "$0")/../.."
. ./packaging/version.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for repo in desktop apps composite keyring server; do mkdir "$work/$repo"; done
printf 'desktop example\n' >"$work/REVISIONS"
fixture() {
    for repo in desktop apps composite keyring server; do
        printf '%s\n' "$1" >"$work/$repo/VERSION"
        printf 'version = "%s"\n' "$1" >"$work/$repo/manifest.toml"
    done
}
prev_arch=0.1.0dev.r20261231000000.gabcdef
prev_dist=0.1.0~dev.r20261231000000.gabcdef
check() {
    fixture "$1"
    package_versions "$work" 1 desktop composite keyring server
    test "$version" = "$2"
    test "$arch_version" = "$3"
    test "$dist" = "$4"
    if command -v vercmp >/dev/null; then test "$(vercmp "$prev_arch" "$arch_version")" -lt 0; fi
    if command -v dpkg >/dev/null; then dpkg --compare-versions "$prev_dist" lt "$dist"; fi
    if command -v rpm >/dev/null; then
        test "$(rpm --eval "%{lua:print(rpm.vercmp('$prev_dist','$dist'))}")" = -1
    fi
    prev_arch=$arch_version
    prev_dist=$dist
}
snapshot=alpha.0.r19700101000001.g$(sha256sum "$work/REVISIONS" | cut -c1-12)
check 1.0.0-dev "1.0.0-$snapshot" "1.0.0$snapshot" "1.0.0~$snapshot"
for suffix in alpha.1 alpha.2 alpha.10 beta.1 rc.1; do
    check "1.0.0-$suffix" "1.0.0-$suffix" "1.0.0$suffix" "1.0.0~$suffix"
done
check 1.0.0 1.0.0 1.0.0 1.0.0
check 1.0.1 1.0.1 1.0.1 1.0.1

reject() {
    if package_versions "$work" 1 desktop composite keyring server 2>/dev/null; then
        echo "Unexpectedly accepted $1" >&2
        exit 1
    fi
}
for bad in '' '1.0' '01.0.0' '1.0.0-alpha' '1.0.0-alpha.0' '1.0.0-beta.01' '1.0.0-rc.1-1' '1.0.0/rc'; do
    fixture "$bad"
    reject "$bad"
done
fixture 1.0.0-alpha.1
printf '1.0.0\n' >"$work/server/VERSION"
reject 'a different server release'
fixture 1.0.0-alpha.1
# Apps are a product of their own.
printf '1.0.3\n' >"$work/apps/VERSION"
rm "$work/apps/manifest.toml"
package_versions "$work" 1 desktop composite keyring server
test "$version" = 1.0.0-alpha.1
package_versions "$work" 1 apps
test "$version" = 1.0.3
fixture 1.0.0-alpha.1
printf 'version = "1.0.0"\n' >"$work/keyring/manifest.toml"
reject 'a stale Keyring manifest'
echo 'Package version checks passed'
