#!/bin/sh
# Releases one product, without touching the others:
#   release.sh desktop|apps|celest VERSION
# Writes the version, commits it and pushes. The Release workflow on GitHub does the rest:
# it builds, signs and publishes, and lopix.org offers the packages. See docs/packaging.md.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
near=$(cd "$here/../.." && pwd)
fail() { printf 'release: %s\n' "$1" >&2; exit 1; }
[ $# = 2 ] || { sed -n '2,3s/^# \{0,1\}//p' "$0" >&2; exit 2; }
# The last one starts the workflow, so everything it builds from must be there before.
case $1 in
    desktop) parts='server composite keyring desktop' ;;
    apps) parts=apps ;;
    celest) parts=web ;;
    *) fail "no product $1: desktop, apps or celest" ;;
esac
number='(0|[1-9][0-9]*)'
printf '%s\n' "$2" | grep -Eqx "$number[.]$number[.]$number(-(alpha|beta|rc)[.][1-9][0-9]*)?" || fail "$2 is no version such as 1.0.0-alpha.3"

# Look at everything first, so that nothing is half done.
for part in libs $parts; do
    repo=$near/lopix-$part
    [ "$(git -C "$repo" symbolic-ref --short HEAD)" = main ] || fail "lopix-$part is not on main"
    git -C "$repo" fetch --quiet origin main || fail "cannot reach GitHub for lopix-$part"
    git -C "$repo" merge-base --is-ancestor FETCH_HEAD main || fail "GitHub has commits of lopix-$part that are not here. Pull first"
    [ "$part" = libs ] && continue
    git -C "$repo" diff --quiet HEAD -- VERSION manifest.toml CHANGELOG.md || fail "lopix-$part has uncommitted changes in VERSION, manifest.toml or CHANGELOG.md"
    [ "$(cat "$repo/VERSION")" != "$2" ] || fail "lopix-$part is at $2 already"
done
last=${parts##* }
[ -z "$(git -C "$near/lopix-$last" ls-remote --tags origin "refs/tags/v$2")" ] || fail "v$2 is released already"

for part in $parts; do
    repo=$near/lopix-$part
    old=$(cat "$repo/VERSION")
    printf '%s\n' "$2" >"$repo/VERSION"
    set -- "$1" "$2" VERSION
    if [ -f "$repo/manifest.toml" ]; then sed -i "s/^version = \"$old\"\$/version = \"$2\"/" "$repo/manifest.toml"; set -- "$@" manifest.toml; fi
    if [ -f "$repo/CHANGELOG.md" ]; then sed -i "s/^## Unreleased\$/## $2/" "$repo/CHANGELOG.md"; set -- "$@" CHANGELOG.md; fi
    product=$1 version=$2
    shift 2
    git -C "$repo" commit --quiet -m "Lopix $version" -- "$@"
    set -- "$product" "$version"
done
for part in libs $parts; do git -C "$near/lopix-$part" push --quiet origin main || fail "could not push lopix-$part. Push it and then lopix-$last by hand"; done
echo "$1 $2 is on its way: https://github.com/Lopix-org/lopix-$last/actions"
