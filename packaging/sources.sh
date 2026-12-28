#!/bin/sh
# Lays out one source for all packages and makes the recipes for it.
#   sources.sh OUT
# Uses the commits that the repositories are on, never their working files.
#   OUT/lopix-VERSION/            server, composite, desktop, apps, libs/REVISION
#   OUT/lopix-VERSION.tar.gz      the same
#   OUT/ficshscript-VERSION.tar.gz  the compiler that builds it
#   OUT/arch, OUT/debian, OUT/fedora   recipe and archives, ready to build
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
libs=$(cd "${LOPIX_LIBS_REPO:-$root/../lopix-libs}" && pwd)
near=$(dirname "$libs")
desktop=$(cd "${DESKTOP_REPO:-$root}" && pwd)
server=$(cd "${LOPIX_SERVER_REPO:-$near/lopix-server}" && pwd)
composite=$(cd "${COMPOSITE_REPO:-$near/lopix-composite}" && pwd)
apps=$(cd "${LOPIX_APPS_REPO:-$near/lopix-apps}" && pwd)
ficsh=$(cd "${FICSH_ROOT:?}" && pwd)
fail() { printf 'sources: %s\n' "$1" >&2; exit 1; }
COMPILER=26.3.4.1
"$ficsh/build/ficshc" --version 2>&1 | grep -qF " $COMPILER " || fail "$ficsh is not FicshScript $COMPILER; set FICSH_ROOT"
export LC_ALL=C TZ=UTC
umask 022

mkdir -p "$1"
out=$(cd "$1" && pwd)
work=$out/.work
rm -rf "$work"; mkdir -p "$work/libs"

# An export of the test queue has no git. Then its files are taken as they are.
count=0 newest=1
take() {
    mkdir -p "$work/$1"
    if top=$(git -C "$2" rev-parse --show-toplevel 2>/dev/null) && [ "$top" -ef "$2" ]; then
        git -C "$2" archive --format=tar HEAD -- . $3 | tar -xf - -C "$work/$1"
        rev=$(git -C "$2" rev-parse HEAD)
        count=$((count + $(git -C "$2" rev-list --count HEAD)))
        t=$(git -C "$2" show -s --format=%ct HEAD)
        [ "$t" -le "$newest" ] || newest=$t
    else
        tar -cf - -C "$2" --exclude=./build --exclude=./tests . | tar -xf - -C "$work/$1"
        rev=unknown
    fi
    printf '%s %s\n' "$1" "$rev" >>"$work/REVISIONS"
}
take server "$server" ''
take composite "$composite" ':(exclude)tests'
take desktop "$desktop" ':(exclude)tests'
take apps "$apps" ':(exclude)tests'
for repo in desktop apps; do
    rev=$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' "$work/$repo/dependencies.lock")
    [ "${#rev}" = 40 ] || fail "$repo/dependencies.lock names no revision of lopix-libs"
    [ -d "$work/libs/$rev" ] && continue
    mkdir "$work/libs/$rev"
    git -C "$libs" archive --format=tar "$rev" src VERSION | tar -xf - -C "$work/libs/$rev"
    printf 'libs %s\n' "$rev" >>"$work/REVISIONS"
done

# All packages have the version of the desktop and the number of commits in all
# repositories. So any new commit makes a newer version of all of them.
number=$(sed 's/-dev$//' "$desktop/VERSION")
dev=
[ "$number" = "$(cat "$desktop/VERSION")" ] || dev=dev
change=r$count.g$(git -C "$desktop" rev-parse --short=7 HEAD 2>/dev/null || echo unknown)
version=$number$dev.$change
name=lopix-$version
rm -rf "${out:?}/$name" "$out/arch" "$out/debian" "$out/fedora"
mv "$work" "$out/$name"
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
    awk -F '\t' -v p="$2" -v k="$3" -v f="$4" '$1 == p && $2 == k { printf f, $3, $5 }' "$here/$1/depends.tsv"
}
hash() { sha256sum "$out/$1" | cut -d ' ' -f 1; }
# Fills the words in @ of a recipe. A line that is only @name:PACKAGE@ becomes
# what the function name prints.
fill() {
    sed -e "s|@VERSION@|$version|g" -e "s|@NUMBER@|$number|g" -e "s|@DEV@|$dev|g" -e "s|@CHANGE@|$change|g" \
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
cp "$out/$name.tar.gz" "$out/$compiler.tar.gz" "$here/arch/lopix-desktop.install" "$out/arch/"

# The folder debian/ of a source tree; the compiler lies beside the sources.
mkdir -p "$out/debian/$name/debian/source"
tar -xf "$out/$name.tar.gz" -C "$out/debian"
tar -xf "$out/$compiler.tar.gz" -C "$out/debian/$name"
mv "$out/debian/$name/$compiler" "$out/debian/$name/ficshscript"
deb_needs() { names debian "$1" needs ' %s,\n'; }
deb_wants() { names debian "$1" wants ' %s,\n'; }
deb_about() { printf 'Description: %s\n' "$(describe "$1")"; }
for f in control changelog rules copyright; do
    fill "$here/debian/$f.in" '+%a, %d %b %Y %H:%M:%S +0000' >"$out/debian/$name/debian/$f"
done
chmod 755 "$out/debian/$name/debian/rules"
cp "$here"/debian/lopix-desktop.p* "$out/debian/$name/debian/"
printf '3.0 (native)\n' >"$out/debian/$name/debian/source/format"

mkdir -p "$out/fedora"
rpm_needs() { names fedora "$1" needs 'Requires: %s\n'; }
rpm_wants() { names fedora "$1" wants 'Recommends: %s\n'; }
rpm_about() { printf 'Summary: %s\n' "$(describe "$1")"; }
rpm_files() {
    sh "$here/tree.sh" list fedora "$1" | awk '
        { n = split($2, p, "/"); d = ""; own = 0
          for (i = 2; i < n; i++) {
            d = d "/" p[i]
            if (p[i] == "lopix" || p[i] ~ /^lopix-/ || p[i] == "Lopix" || p[i] == "NetworkManager.service.wants") own = 1
            if (own) { if (!(d in seen)) print "%dir " d; seen[d] }
          }
          if ($1 == "config") print "%config(noreplace) " $2
          else if ($2 ~ /\/man\//) print $2 "*"
          else print $2 }'
}
fill "$here/fedora/lopix.spec.in" '+%a %b %d %Y' >"$out/fedora/lopix.spec"
cp "$out/$name.tar.gz" "$out/$compiler.tar.gz" "$out/fedora/"
printf '%s\n' "$name" >"$out/current"
printf 'version %s\nsource  %s\nrecipes %s/arch %s/debian %s/fedora\n' "$version" "$out/$name.tar.gz" "$out" "$out" "$out"
