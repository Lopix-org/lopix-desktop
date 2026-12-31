#!/bin/sh
# Releases one product, without touching the others. See docs/packaging.md.
#   release.sh build desktop|apps|celest ...   Arch packages from the committed sources, in a sandbox
#   release.sh draft desktop|apps|celest ...   signs them, pushes the commits and a tag, and makes a
#                                              draft release on GitHub. Nobody sees it until you press Publish.
# The site finds a published release by itself. Needs bubblewrap and pacman-contrib. The second step
# also needs gh, Go with the plugin-catalog repository, and the release key.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
near=$(dirname "$root")
KEY=988C74078FD8E2F0F6A646C8742AF6C57775B9AE
: "${FICSH_ROOT:=$HOME/Desktop/FicshScript}" "${PLUGIN_CATALOG:=$HOME/Desktop/plugin-catalog}"
: "${OUT:=$root/build/release}" "${JOBS:=4}"
export FICSH_ROOT LOPIX_MAINTAINER_EMAIL=packages@lopix.org
fail() { printf 'release: %s\n' "$1" >&2; exit 1; }
usage() { sed -n '2,5s/^# \{0,1\}//p' "$0" >&2; exit 2; }

# Sets repo, where a product is released, tagged, the repositories with its version,
# and pushed, the others that its source comes from.
about() {
    case $1 in
        desktop) repo=lopix-desktop tagged='lopix-server lopix-composite lopix-keyring lopix-desktop' pushed=lopix-libs ;;
        apps) repo=lopix-apps tagged=lopix-apps pushed='lopix-libs lopix-desktop' ;;
        celest) repo=lopix-web tagged=lopix-web pushed='lopix-libs lopix-desktop' ;;
        *) fail "no product $1: desktop, apps or celest" ;;
    esac
    version=$(git -C "$near/$repo" show HEAD:VERSION)
    tag=v$version
    done=$OUT/$1-$tag
}

build() {
    for p; do about "$p"; done
    sh "$here/sources.sh" "$OUT/work" "$@"
    for p; do
        about "$p"
        arch=$OUT/work/$p/arch
        engine=$(sed -n "s/^source=.*'.*\/\(ladybird-[^']*\)')$/\1/p" "$arch/PKGBUILD")
        [ -z "$engine" ] || [ ! -f "$near/lopix-web/build/engine/$engine" ] || cp "$near/lopix-web/build/engine/$engine" "$arch/"
        # A package says where it was built and what was installed there. That is /build and what
        # the build needs, not the folders and programs of the person who makes the release.
        cat >"$arch/pacman" <<'SH'
#!/bin/sh
[ "$*" = -Qi ] || exec /usr/bin/pacman "$@"
exec /usr/bin/pacman -Qi $(cat /build/used)
SH
        chmod 755 "$arch/pacman"
        # shellcheck disable=SC2046 # words
        (cd "$arch" && for n in base-devel $(makepkg --printsrcinfo | sed -n 's/^\t\(make\)\{0,1\}depends = \([^<>=]*\).*/\2/p' | grep -v '^lopix' | sort -u); do
            pactree -lu "$n"; done | sed 's/[<>=].*//' | sort -u >used)
        bwrap --unshare-all --share-net --die-with-parent --new-session --clearenv --ro-bind /usr /usr --ro-bind /etc /etc \
            --ro-bind /var/lib/pacman /var/lib/pacman --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib /lib64 \
            --dev /dev --proc /proc --tmpfs /tmp --ro-bind-try /run/systemd/resolve /run/systemd/resolve --bind "$arch" /build --chdir /build \
            --setenv PATH /usr/bin:/usr/bin/core_perl --setenv HOME /tmp --setenv LANG C.UTF-8 --setenv JOBS "$JOBS" \
            --setenv PACMAN /build/pacman --setenv PACKAGER 'Lopix <packages@lopix.org>' \
            --setenv SOURCE_DATE_EPOCH "$(tar -tvf "$OUT/work/$p"/*.tar.gz --full-time --utc 2>/dev/null | awk 'NR == 1 { print $4 " " $5 }' | date -u -f - +%s)" \
            makepkg --force --cleanbuild >"$arch/log" 2>&1 || { tail -20 "$arch/log" >&2; fail "$p does not build, see $arch/log"; }
        for file in "$arch"/*.pkg.tar.zst; do
            case ${file##*/} in ladybird-*) continue ;; esac
            if bsdtar -xOf "$file" .BUILDINFO | grep -F -e "$HOME" -e "$(id -un)"; then fail "$file names the builder"; fi
        done
        rm -rf "$done"
        mkdir -p "$done/packages"
        find "$arch" -maxdepth 1 -name 'lopix*.pkg.tar.zst' -exec cp {} "$done/packages/" \;
        cp "$OUT/work/$p"/*.tar.gz "$OUT/work/$p"/lopix*/REVISIONS "$done/"
        printf '%s %s: %s packages in %s\n' "$p" "$version" "$(find "$done/packages" -type f | wc -l)" "$done"
    done
}

# What the changelog says about this version, and how to install it.
notes() {
    awk -v head="## $version" '$0 == head { on = 1; next } /^## / { on = 0 } on' "$near/$repo/CHANGELOG.md" |
        sed -e '/./,$!d' -e "s,](\([^:)]*\)),](https://github.com/Lopix-org/$repo/blob/$tag/\1),g"
    name=$1
    [ "$1" = desktop ] && name='' || name=" -s -- $1"
    printf '\n## Install\n\n```sh\ncurl -fsSL https://lopix.org/install.sh | sh%s\n```\n\n' "$name"
    printf 'Packages for Arch Linux and CachyOS. [Other ways to install](https://lopix.org/docs/). The packages are signed with\n`%s`.\n' "$KEY"
}
draft() {
    gh auth status >/dev/null 2>&1 || gh auth login -h github.com
    (cd "$PLUGIN_CATALOG" && go build -o "$OUT/lopix-repo" ./cmd/lopix-repo)
    # Everything that can be wrong is looked at before anything leaves this computer.
    for p; do
        about "$p"
        [ -d "$done/packages" ] || fail "run this first: release.sh build $p"
        for r in $tagged $pushed; do
            [ "$(git -C "$near/$r" symbolic-ref --short HEAD)" = main ] || fail "$r is not on main"
            rev=$(git -C "$near/$r" rev-parse HEAD)
            case $r in lopix-libs) ;; *) grep -qx "${r#lopix-} $rev" "$done/REVISIONS" || fail "$r has changed since the build of $p" ;; esac
        done
        ! gh release view "$tag" --repo "Lopix-org/$repo" >/dev/null 2>&1 || fail "$repo has a release $tag already"
        rm -rf "$done/arch"
        "$OUT/lopix-repo" build -product "$p" -tag "$tag" -key "$KEY" -target arch -out "$done/arch" "$done/packages"
    done
    for p; do
        about "$p"
        for r in $pushed $tagged; do git -C "$near/$r" push --quiet origin main || fail "could not push $r"; done
        for r in $tagged; do
            git -C "$near/$r" rev-parse -q --verify "refs/tags/$tag" >/dev/null || git -C "$near/$r" tag -m "Lopix $version" "$tag"
            git -C "$near/$r" push --quiet origin "refs/tags/$tag"
        done
        notes "$p" >"$done/notes.md"
        case $p in desktop) title="Lopix $version" ;; apps) title="Lopix apps $version" ;; celest) title="Celest $version" ;; esac
        case $version in *-*) pre=--prerelease ;; *) pre='' ;; esac
        gh release create "$tag" --repo "Lopix-org/$repo" --verify-tag --draft $pre --title "$title" --notes-file "$done/notes.md" \
            "$done"/arch/* "$done"/*.tar.gz "$done/REVISIONS"
    done
    printf '\nThese are drafts. Look at them and press Publish. The site offers them within ten minutes.\n'
}

[ $# -ge 2 ] || usage
step=$1
shift
case $step in build | draft) "$step" "$@" ;; *) usage ;; esac
