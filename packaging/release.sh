#!/bin/sh
# Releases one product, without touching the others:
#   release.sh server|composite|keyring|desktop|apps|celest|libs VERSION
# Writes the version, commits it and pushes. The Release workflow on GitHub does the rest:
# it builds, signs and publishes, and lopix.org offers the packages. See docs/packaging.md.
set -eu
near=$(cd "$(dirname "$0")/../.." && pwd)
fail() { printf 'release: %s\n' "$1" >&2; exit 1; }
[ $# = 2 ] || { sed -n '2,3s/^# \{0,1\}//p' "$0" >&2; exit 2; }
product=$1 version=$2
case $product in
    server | composite | keyring | desktop | apps | libs) name=lopix-$product ;;
    celest) name=lopix-web ;;
    *) fail "no product $product: server, composite, keyring, desktop, apps, celest or libs" ;;
esac
number='(0|[1-9][0-9]*)'
printf '%s\n' "$version" | grep -Eqx "$number[.]$number[.]$number(-(alpha|beta|rc)[.][1-9][0-9]*)?" || fail "$version is no version such as 1.0.0-alpha.3"

# GitHub builds with the recipes of lopix-desktop and the library that is pinned, so those go up
# first. Look at everything before, so that nothing is half done.
others=$(printf '%s\n' lopix-libs lopix-desktop | grep -vx "$name")
for part in $others "$name"; do
    git=$near/$part
    [ "$(git -C "$git" symbolic-ref --short HEAD)" = main ] || fail "$part is not on main"
    git -C "$git" fetch --quiet origin main || fail "cannot reach GitHub for $part"
    git -C "$git" merge-base --is-ancestor FETCH_HEAD main || fail "GitHub has commits of $part that are not here. Pull first"
done
for part in $others; do
    [ "$(git -C "$near/$part" diff --name-only origin/main main -- VERSION)" = '' ] || fail "$part has a version that is not on GitHub. Release that first"
done
cd "$near/$name"
set -- VERSION
for file in manifest.toml CHANGELOG.md; do [ ! -f "$file" ] || set -- "$@" "$file"; done
[ "$product" != libs ] || set -- "$@" README.md tests/source_package/metadata.fsc
git diff --quiet HEAD -- "$@" || fail "$name has uncommitted changes in one of: $*"
old=$(cat VERSION)
[ "$old" != "$version" ] || fail "$name is at $version already"
[ -z "$(git ls-remote --tags origin "refs/tags/v$version")" ] || fail "v$version is released already"

printf '%s\n' "$version" >VERSION
[ ! -f manifest.toml ] || sed -i "s/^version = \"$old\"\$/version = \"$version\"/" manifest.toml
[ ! -f CHANGELOG.md ] || sed -i "s/^## Unreleased\$/## $version/" CHANGELOG.md
[ "$product" != libs ] || sed -i "s/$old/$version/g" README.md tests/source_package/metadata.fsc
git commit --quiet -m "Lopix $version" -- "$@"
for part in $others "$name"; do
    git -C "$near/$part" push --quiet origin main || fail "could not push $part. Push it, and then $name, by hand"
done
echo "$product $version is on its way: https://github.com/Lopix-org/$name/actions"
