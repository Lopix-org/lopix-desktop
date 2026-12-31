#!/bin/sh
# Lays out one source for all packages and makes the recipes for it.
#   sources.sh OUT
# Uses the commits that the repositories are on, never their working files.
#   OUT/lopix-VERSION/            server, composite, desktop, apps, keyring, libs/REVISION
#   OUT/lopix-VERSION.tar.gz      the same
#   OUT/ficshscript-VERSION.tar.gz  the compiler that builds it
#   OUT/arch, OUT/debian, OUT/fedora, OUT/openmandriva   native recipes
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
libs=$(cd "${LOPIX_LIBS_REPO:-$root/../lopix-libs}" && pwd)
near=$(dirname "$libs")
desktop=$(cd "${DESKTOP_REPO:-$root}" && pwd)
server=$(cd "${LOPIX_SERVER_REPO:-$near/lopix-server}" && pwd)
composite=$(cd "${COMPOSITE_REPO:-$near/lopix-composite}" && pwd)
apps=$(cd "${LOPIX_APPS_REPO:-$near/lopix-apps}" && pwd)
keyring=$(cd "${LOPIX_KEYRING_REPO:-$near/lopix-keyring}" && pwd)
ficsh=$(cd "${FICSH_ROOT:?}" && pwd)
fail() { printf 'sources: %s\n' "$1" >&2; exit 1; }
git -C "$root" diff --quiet HEAD -- package.mk packaging/ ||
    fail "commit packaging changes before generating a package"
COMPILER=26.3.4.1
"$ficsh/build/ficshc" --version 2>&1 | grep -qF " $COMPILER " || fail "$ficsh is not FicshScript $COMPILER; set FICSH_ROOT"
export LC_ALL=C TZ=UTC
umask 022

mkdir -p "$1"
out=$(cd "$1" && pwd)
work=$out/.work
rm -rf "$work"; mkdir -p "$work/libs"

# Archive only the inputs used by tree.sh. Never fall back to the working tree.
newest=1
take() {
    part=$1 repo=$2
    shift 2
    top=$(git -C "$repo" rev-parse --show-toplevel) || fail "$part needs a Git checkout"
    [ "$top" -ef "$repo" ] || fail "$repo must be its own repository"
    rev=$(git -C "$repo" rev-parse --verify HEAD)
    mkdir "$work/$part"
    git -C "$repo" archive --format=tar --output="$out/.input.tar" "$rev" -- "$@"
    tar -xf "$out/.input.tar" -C "$work/$part"
    rm "$out/.input.tar"
    t=$(git -C "$repo" show -s --format=%ct "$rev")
    [ "$t" -le "$newest" ] || newest=$t
    printf '%s %s\n' "$part" "$rev" >>"$work/REVISIONS"
}
take server "$server" src LICENSE NOTICE docs/package.md VERSION docs/lopix-server.1 docs/lopix-display-check.1 \
    tests/display_check.fsc tests/display_hardware.fsc tests/dri3_live.fsc tests/present_live.fsc tests/vkms/timing.fsc
take composite "$composite" src LICENSE NOTICE docs/package.md VERSION manifest.toml
take desktop "$desktop" src LICENSE NOTICE manifest.toml tools/emoji-names.py docs/packaging.md package.mk keyring-agent.mk VERSION docs/guide.md dependencies.lock packaging samples session themes
take apps "$apps" src LICENSE NOTICE data dependencies.lock VERSION
take keyring "$keyring" src/daemon.fsc src/keyring src/login dependencies.lock LICENSE NOTICE VERSION manifest.toml docs/guide.md
for repo in desktop apps keyring; do
    rev=$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' "$work/$repo/dependencies.lock")
    [ "${#rev}" = 40 ] || fail "$repo/dependencies.lock names no revision of lopix-libs"
    case $repo in
        desktop) desktop_rev=$rev ;;
        keyring) [ "$rev" = "$desktop_rev" ] || fail "desktop and keyring pin different transfer code" ;;
    esac
    if [ ! -d "$work/libs/$rev" ]; then
        mkdir "$work/libs/$rev"
        git -C "$libs" archive --format=tar --output="$out/.input.tar" "$rev" src VERSION LICENSE NOTICE
        tar -xf "$out/.input.tar" -C "$work/libs/$rev"
        rm "$out/.input.tar"
        printf 'libs %s\n' "$rev" >>"$work/REVISIONS"
    fi
    mkdir "$work/$repo/lopix-libs"
    cp "$work/libs/$rev/LICENSE" "$work/libs/$rev/NOTICE" "$work/$repo/lopix-libs/"
done

. "$work/desktop/packaging/version.sh"
package_versions "$work" "$newest"
# Local recipes use a non-routable address unless the packager supplies one.
email=${LOPIX_MAINTAINER_EMAIL:-lopix@localhost}
case $email in *[!A-Za-z0-9.@_+-]*|*@*@*|@*|*@) fail 'invalid maintainer email' ;; *@*) ;; *) fail 'missing maintainer email' ;; esac
name=lopix-$version
rm -rf "${out:?}/$name" "$out/arch" "$out/debian" "$out/fedora" "$out/openmandriva"
mv "$work" "$out/$name"
# Use the same revision for recipes, tables and the installed files.
here=$out/$name/desktop/packaging
pack() { # ARCHIVE TIME FOLDER NAMES...
    archive=$1 time=$2 folder=$3; shift 3
    tar --sort=name --owner=0 --group=0 --numeric-owner --mtime="@$time" --mode=go=rX,u+w \
        -cf - -C "$folder" "$@" | gzip -n -9 >"$archive"
}
pack "$out/$name.tar.gz" "$newest" "$out" "$name"
compiler=ficshscript-$COMPILER
pack "$out/$compiler.tar.gz" 1 "$ficsh" --transform="s,^,$compiler/," build/ficshc std LICENSE.md

# ---- Recipes ----------------------------------------------------------------
names() { # DISTRIBUTION PACKAGE needs|wants FORMAT; %1$s is the name, %2$s what for
    awk -F '\t' -v distro="$1" -v p="$2" -v k="$3" -v f="$4" '
        $1 == p && $2 == k {
            name = $3
            # Keep bare package names in depends.tsv for the index and installer.
            if (name == "openssl") name = name ">=4"
            if (name == "openssl-libs") name = name " >= %{lopix_openssl_min}"
            if (name == "lib64crypto3") name = name " >= 3.2"
            if (name == "lib64systemd") name = name " >= 245"
            if (name == "libc6" && p == "lopix-keyring-login") name = name " (>= 2.39)"
            if (name == "libssl3t64") name = name " (>= 3.2)"
            if (name == "libsystemd0") name = name (p == "lopix-keyring-login" ? " (>= 254)" : " (>= 245)")
            if (name == "glibc" && p == "lopix-keyring-login") name = name ">=2.39"
            if (name == "systemd-libs") name = name (p == "lopix-keyring-login" ? ">=254" : distro == "arch" ? ">=245" : " >= 245")
            if (index(name, " | ") && distro == "arch") {
                # optdepends takes one package name per entry.
                if (k != "wants") exit 1
                n = split(name, alternatives, / [|] /)
                for (i = 1; i <= n; ++i) printf f, alternatives[i], $5
                next
            }
            if ((distro == "fedora" || distro == "openmandriva") && gsub(/ [|] /, " or ", name)) name = "(" name ")"
            printf f, name, $5
        }' "$here/$1/depends.tsv"
}
hash() { sha256sum "$out/$1" | cut -d ' ' -f 1; }
# Fills the words in @ of a recipe. A line that is only @name:PACKAGE@ becomes
# what the function name prints.
fill() {
    sed -e "s|@VERSION@|$version|g" -e "s|@ARCH_VERSION@|$arch_version|g" -e "s|@DIST_VERSION@|$dist|g" \
        -e "s|@MAINTAINER_EMAIL@|$email|g" \
        -e "s|@RPM_TARGET@|${rpm_target:-}|g" \
        -e "s|@COMPILER@|$compiler|g" -e "s|@EPOCH@|$newest|g" \
        -e "s|@DATE@|$(date -u -d "@$newest" "$2")|g" \
        -e "s|@SOURCE_SHA@|$(hash "$name.tar.gz")|g" -e "s|@COMPILER_SHA@|$(hash "$compiler.tar.gz")|g" "$1" |
        while IFS= read -r line; do
            case $line in
            @*:*@) word=${line#@}; word=${word%@}; "${word%%:*}" "${word#*:}" ;;
            *) printf '%s\n' "$line" ;;
            esac
        done
}
describe() { sed -n "s/^$1	//p" "$here/descriptions.tsv"; }

mkdir -p "$out/arch"
arch_needs() { names arch "$1" needs "    '%s'\n"; }
arch_wants() { names arch "$1" wants "    '%s: %s'\n"; }
arch_config() { sh "$here/tree.sh" list arch "$1" | sed -n "s|^config /\(.*\)|    '\1'|p"; }
arch_about() { printf "    pkgdesc='%s'\n" "$(describe "$1")"; }
fill "$here/arch/PKGBUILD.in" +%F >"$out/arch/PKGBUILD"
cp "$out/$name.tar.gz" "$out/$compiler.tar.gz" "$here"/arch/*.install "$out/arch/"

# Separate upstream archives allow Debian to track its own packaging revision.
mkdir -p "$out/debian/$name/debian/source"
cp "$out/$name.tar.gz" "$out/debian/lopix_$dist.orig.tar.gz"
cp "$out/$compiler.tar.gz" "$out/debian/lopix_$dist.orig-ficshscript.tar.gz"
tar -xf "$out/$name.tar.gz" -C "$out/debian"
tar -xf "$out/$compiler.tar.gz" -C "$out/debian/$name"
mv "$out/debian/$name/$compiler" "$out/debian/$name/ficshscript"
deb_needs() { names debian "$1" needs ' %s,\n'; }
deb_wants() { names debian "$1" wants ' %s,\n'; }
deb_about() { printf 'Description: %s\n' "$(describe "$1")"; }
# Debian copyright paragraphs use a leading space and a dot for blank lines.
deb_text() {
    case $1 in
        branding) sed -n '/^Lopix branding$/,$p' "$out/$name/apps/NOTICE" ;;
        unicode) sed -n '/^UNICODE LICENSE V3$/,$p' "$out/$name/desktop/NOTICE" ;;
        *) cat "$out/debian/$name/$1" ;;
    esac | sed -e 's/^/ /' -e 's/^ $/ ./'
}
for f in control changelog rules copyright; do
    fill "$here/debian/$f.in" '+%a, %d %b %Y %H:%M:%S +0000' >"$out/debian/$name/debian/$f"
done
chmod 755 "$out/debian/$name/debian/rules"
cp "$here"/debian/lopix-desktop.p* "$here"/debian/lopix-keyring-login.p* "$out/debian/$name/debian/"
printf '3.0 (quilt)\n' >"$out/debian/$name/debian/source/format"

rpm_needs() { names "$rpm_target" "$1" needs 'Requires: %s\n'; }
rpm_wants() { names "$rpm_target" "$1" wants 'Recommends: %s\n'; }
rpm_about() { printf 'Summary: %s\n' "$(describe "$1")"; }
rpm_files() {
    sh "$here/tree.sh" list "$rpm_target" "$1" | awk '
        { n = split($2, p, "/"); d = ""; own = 0
          for (i = 2; i < n; i++) {
            d = d "/" p[i]
            if (p[i] == "lopix" || p[i] ~ /^lopix-/ || p[i] == "Lopix" || p[i] == "NetworkManager.service.wants") own = 1
            if (own) { if (!(d in seen)) print "%dir " d; seen[d] }
          }
          if ($1 == "config") print "%config(noreplace) " $2
          else if ($2 ~ /^\/usr\/share\/licenses\//) print "%license " $2
          else if ($2 ~ /\/man\//) print $2 "*"
          else print $2 }'
}
for rpm_target in fedora openmandriva; do
    mkdir -p "$out/$rpm_target"
    fill "$here/rpm/lopix.spec.in" '+%a %b %d %Y' >"$out/$rpm_target/lopix.spec"
    cp "$out/$name.tar.gz" "$out/$compiler.tar.gz" "$out/$rpm_target/"
done
printf '%s\n' "$name" >"$out/current"
printf 'version %s\nsource  %s\nrecipes %s/arch %s/debian %s/fedora %s/openmandriva\n' "$version" "$out/$name.tar.gz" "$out" "$out" "$out" "$out"
