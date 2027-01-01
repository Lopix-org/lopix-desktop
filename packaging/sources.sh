#!/bin/sh
# Makes the source and the recipes of each product. A product has its own version
# and its own release, so that one can be updated without the others.
#   sources.sh OUT [server|composite|keyring|desktop|apps|celest|libs ...]     the first five unless named
# Uses the commits that the repositories are on, never their working files.
#   OUT/lopix-VERSION/       all parts together, for the checks and the test bundle
# With LOPIX_SELECTIVE=1, omit this combined tree and require only the checkouts
# listed by inputs.sh for the requested products.
#   OUT/PRODUCT/             per product:
#     NAME-VERSION.tar.gz, ficshscript-VERSION.tar.gz   its source and the compiler
#     arch, debian, fedora, openmandriva                native recipes
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
# A Server or Composite export can use the usual sibling paths without a
# library checkout. Only take() and the library pins need to open a repository.
libs=${LOPIX_LIBS_REPO:-$root/../lopix-libs}
near=$(dirname "$libs")
desktop=${DESKTOP_REPO:-$root}
keyring=${LOPIX_KEYRING_REPO:-$near/lopix-keyring}
ficsh=$(cd "${FICSH_ROOT:?}" && pwd)
fail() { printf 'sources: %s\n' "$1" >&2; exit 1; }
git -C "$root" diff --quiet HEAD -- package.mk packaging/ ||
    fail "commit packaging changes before generating a package"
export LC_ALL=C TZ=UTC
COMPILER=$("$ficsh/build/ficshc" --version 2>&1 | sed -n '1s/^ficshc \([0-9.]*\) .*/\1/p')
# A source checkout can have an older executable in build/. Check the standard
# library against the matching FicshScript tag (LC_ALL=C, from the kit root).
case $COMPILER in
    26.3.4.1) std_sha=7e9573ca26a04440255cd98ade63da695f6078b196106eef6d77bf79f34c33f8 ;;
    26.3.4.2) std_sha=55a1607041faf4551dd317eacceff16719756067dacb5ccd1b6186d20326add1 ;;
    *) fail "$ficsh is FicshScript ${COMPILER:-of no known version}, not 26.3.4.1 or 26.3.4.2; set FICSH_ROOT" ;;
esac
stdlib=$(cd "$ficsh" && sha256sum std/*.fsc | sha256sum)
[ "${stdlib%% *}" = "$std_sha" ] || fail "$ficsh/std does not match ficshc $COMPILER; set FICSH_ROOT to a matching kit"
[ -f "$ficsh/LICENSE.md" ] || fail "$ficsh lacks LICENSE.md"
umask 022

mkdir -p "$1"
out=$(cd "$1" && pwd)
shift
default='server composite keyring desktop apps'
[ $# -gt 0 ] || set -- $default
products=$*
selective=${LOPIX_SELECTIVE:-0}
[ "$selective" = 1 ] || set -- "$@" $default
parts=$*
inputs=$(sh "$here/inputs.sh" "$@")
needs() { case " $inputs " in *" lopix-$1 "*) return 0 ;; *) return 1 ;; esac; }
if needs server && [ "$COMPILER" = 26.3.4.1 ]; then
    fail "Server needs GfxReadback; set FICSH_ROOT to FicshScript 26.3.4.2"
fi
work=$out/.work
rm -rf "$work" "$out/.times"; mkdir -p "$work/libs"

# Archive only the inputs used by tree.sh. Never fall back to the working tree.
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
    printf '%s %s\n' "$part" "$rev" >>"$work/REVISIONS"
    printf '%s %s\n' "$part" "$(git -C "$repo" show -s --format=%ct "$rev")" >>"$out/.times"
}
# Keep the original order in REVISIONS, including for snapshot versions.
if needs server; then
    take server "${LOPIX_SERVER_REPO:-$near/lopix-server}" src LICENSE NOTICE docs/package.md VERSION docs/lopix-server.1 docs/lopix-display-check.1 \
        tests/display_check.fsc tests/display_hardware.fsc tests/dri3_live.fsc tests/present_live.fsc tests/vkms/timing.fsc
fi
if needs composite; then
    take composite "${COMPOSITE_REPO:-$near/lopix-composite}" src LICENSE NOTICE docs/package.md VERSION manifest.toml
fi
case " $parts " in
    *' desktop '*) take desktop "$desktop" src LICENSE NOTICE manifest.toml tools/emoji-names.py docs/packaging.md package.mk keyring-agent.mk VERSION docs/guide.md dependencies.lock packaging samples session themes ;;
    *' keyring '*) take desktop "$desktop" packaging dependencies.lock ;;
    *) take desktop "$desktop" packaging ;;
esac
if needs apps; then
    take apps "${LOPIX_APPS_REPO:-$near/lopix-apps}" src LICENSE NOTICE data dependencies.lock VERSION
fi
case " $parts " in
    *' keyring '*) take keyring "$keyring" src/daemon.fsc src/keyring src/login dependencies.lock LICENSE NOTICE VERSION manifest.toml docs/guide.md ;;
    *' desktop '*) take keyring "$keyring" dependencies.lock ;;
esac
if needs web; then
    take web "${LOPIX_WEB_REPO:-$near/lopix-web}" LICENSE NOTICE VERSION Makefile dependencies.lock src data engine fetch agent helper
fi
# The library as its own product is what main has, not a revision that somebody pinned.
case " $products " in *' libs '*) take toolkit "$libs" src docs examples LICENSE NOTICE VERSION manifest.toml install.mk ;; esac
for repo in desktop apps keyring web; do
    [ -d "$work/$repo" ] || continue
    if [ "$repo" = desktop ] && ! needs keyring; then continue; fi
    rev=$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' "$work/$repo/dependencies.lock")
    [ "${#rev}" = 40 ] || fail "$repo/dependencies.lock names no revision of lopix-libs"
    case $rev in *[!0-9a-f]*) fail "$repo/dependencies.lock names an invalid revision of lopix-libs" ;; esac
    case $repo in
        desktop) desktop_rev=$rev ;;
        keyring) case " $products " in *' desktop '* | *' keyring '*)
            [ "$rev" = "$desktop_rev" ] || fail "desktop and keyring pin different transfer code" ;;
        esac ;;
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
# Local recipes use a non-routable address unless the packager supplies one.
email=${LOPIX_MAINTAINER_EMAIL:-lopix@localhost}
case $email in *[!A-Za-z0-9.@_+-]*|*@*@*|@*|*@) fail 'invalid maintainer email' ;; *@*) ;; *) fail 'missing maintainer email' ;; esac
# The newest commit of these parts is the time of everything made from them.
newest_of() {
    newest=1
    for part; do
        t=$(sed -n "s/^$part //p" "$out/.times")
        [ "$t" -le "$newest" ] || newest=$t
    done
}
if [ "$selective" = 1 ]; then
    whole=$work
else
    newest_of $default
    package_versions "$work" "$newest" desktop
    whole=$out/lopix-$version
    rm -rf "$whole"
    mv "$work" "$whole"
    printf '%s\n' "${whole##*/}" >"$out/current"
fi
pack() { # ARCHIVE TIME FOLDER NAMES...
    archive=$1 time=$2 folder=$3; shift 3
    tar --sort=name --owner=0 --group=0 --numeric-owner --mtime="@$time" --mode=go=rX,u+w \
        -cf - -C "$folder" "$@" | gzip -n -9 >"$archive"
}
compiler=ficshscript-$COMPILER
pack "$out/$compiler.tar.gz" 1 "$ficsh" --transform="s,^,$compiler/," build/ficshc std LICENSE.md

APPS='lopix-larp lopix-explorer lopix-lopad lopix-crisp lopix-helix lopix-taskmanager'

# ---- Recipes ----------------------------------------------------------------
names() { # DISTRIBUTION PACKAGE needs|wants FORMAT; %1$s is the name, %2$s what for
    awk -F '\t' -v distro="$1" -v p="$2" -v k="$3" -v f="$4" -v apps=" $APPS lopix-libs " '
        # Every app needs what lopix-apps lists. That package itself only needs the apps.
        ($1 == "lopix-apps" ? index(apps, " " p " ") : $1 == p) && $2 == k {
            name = $3
            # Keep bare package names in depends.tsv for the index and installer.
            if (name == "openssl") name = name ">=4"
            if (name == "openssl-libs") name = name " >= %{lopix_openssl_min}"
            if (name == "lib64crypto3") name = name " >= 3.2"
            if (name == "lib64systemd") name = name " >= 245"
            if (name == "libc6" && p == "lopix-keyring-login") name = name " (>= 2.39)"
            # Only the keyring needs more. The desktop also runs with 3.0 of Ubuntu 24.04.
            if (name == "libssl3t64" && p ~ /^lopix-keyring/) name = name " (>= 3.2)"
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
hash() { sha256sum "$1" | cut -d ' ' -f 1; }
# What Celest says about its engine. Nothing in the other products.
pin() { [ ! -f "$dir/$name/web/engine/pin.tsv" ] || sed -n "s/^$1	//p" "$dir/$name/web/engine/pin.tsv"; }
# Fills the words in @ of a recipe. A line that is only @name:PACKAGE@ becomes
# what the function name prints.
fill() {
    sed -e "s|@VERSION@|$version|g" -e "s|@ARCH_VERSION@|$arch_version|g" -e "s|@DIST_VERSION@|$dist|g" \
        -e "s|@MAINTAINER_EMAIL@|$email|g" \
        -e "s|@RPM_TARGET@|${rpm_target:-}|g" \
        -e "s|@ENGINE_VERSION@|$(pin version)|g" -e "s|@ENGINE_ADDRESS@|$(pin address)|g" \
        -e "s|@ENGINE_FILE@|$(basename "$(pin address)")|g" -e "s|@ENGINE_SHA@|$(pin sha256)|g" -e "s|@ENGINE_PROTOCOL@|$(pin protocol)|g" \
        -e "s|@PACKAGE@|$base|g" -e "s|@PART@|$main|g" \
        -e "s|@ABOUT@|$(describe "$base")|g" \
        -e "s|@COMPILER@|$compiler|g" -e "s|@EPOCH@|$newest|g" \
        -e "s|@DATE@|$(date -u -d "@$newest" "$2")|g" \
        -e "s|@SOURCE_SHA@|$(hash "$dir/$name.tar.gz")|g" -e "s|@COMPILER_SHA@|$(hash "$out/$compiler.tar.gz")|g" "$1" |
        while IFS= read -r line; do
            case $line in
            @*:*@) word=${line#@}; word=${word%@}; "${word%%:*}" "${word#*:}" ;;
            *) printf '%s\n' "$line" ;;
            esac
        done
}
describe() { sed -n "s/^$1	//p" "$here/descriptions.tsv"; }

# One recipe line for each app: @each:FUNCTION@ calls FUNCTION with every app.
each() { for p in $APPS; do "$1" "$p"; done; }

# A second sentence about a package.
more() {
    case $1 in
        lopix-server) echo 'It draws on the graphics card or in memory and runs unchanged X11 programs. Any desktop can use it.' ;;
        lopix-keyring) echo 'Existing Secret Service providers and login configuration stay as they are.' ;;
        lopix-composite) echo 'It adds shadows, rounded corners and transparency to the windows of any X11 session.' ;;
        *) echo 'It is one program that also runs outside the Lopix desktop.' ;;
    esac
}

arch_needs() { names arch "$1" needs "    '%s'\n"; }
arch_wants() { names arch "$1" wants "    '%s: %s'\n"; }
arch_config() { sh "$here/tree.sh" list arch "$1" | sed -n "s|^config /\(.*\)|    '\1'|p"; }
arch_about() { printf "    pkgdesc='%s'\n" "$(describe "$1")"; }
arch_same() { printf '    "%s=$pkgver"\n' "$1"; }
arch_app() {
    printf "package_%s() {\n    license=('GPL-3.0-only' 'MIT' 'LicenseRef-Lopix-Branding')\n" "$1"
    arch_about "$1"
    printf '    depends=(\n'; arch_needs "$1"
    printf '    )\n    optdepends=(\n'; arch_wants "$1"
    printf '    )\n    _stage\n}\n'
}
arch() {
    mkdir "$dir/arch"
    fill "$here/arch/$1" +%F >"$dir/arch/PKGBUILD"
    cp "$dir/$name.tar.gz" "$out/$compiler.tar.gz" "$dir/arch/"
}

deb_needs() { names debian "$1" needs ' %s,\n'; }
deb_wants() { names debian "$1" wants ' %s,\n'; }
deb_about() { printf 'Description: %s\n' "$(describe "$1")"; }
deb_same() { printf ' %s (= ${binary:Version}),\n' "$1"; }
deb_app() {
    printf 'Package: %s\nArchitecture: amd64\nDepends:\n' "$1"; deb_needs "$1"
    printf ' ${misc:Depends}\n'
    if [ -n "$(deb_wants "$1")" ]; then printf 'Recommends:\n'; deb_wants "$1" | sed '$s/,$//'; fi
    deb_about "$1"
    printf ' %s\n\n' "$(more "$1")"
}
# Debian copyright paragraphs use a leading space and a dot for blank lines.
deb_text() {
    case $1 in
        branding) sed -n '/^Lopix branding$/,$p' "$whole/apps/NOTICE" ;;
        unicode) sed -n '/^UNICODE LICENSE V3$/,$p' "$whole/desktop/NOTICE" ;;
        *) cat "$dir/debian/$name/$1" ;;
    esac | sed -e 's/^/ /' -e 's/^ $/ ./'
}
# debian PACKAGE ENDING   Separate upstream archives allow Debian to track its own packaging revision.
debian() {
    mkdir -p "$dir/debian/$name/debian/source"
    cp "$dir/$name.tar.gz" "$dir/debian/$1_$dist.orig.tar.gz"
    cp "$out/$compiler.tar.gz" "$dir/debian/$1_$dist.orig-ficshscript.tar.gz"
    tar -xf "$dir/$name.tar.gz" -C "$dir/debian"
    tar -xf "$out/$compiler.tar.gz" -C "$dir/debian/$name"
    mv "$dir/debian/$name/$compiler" "$dir/debian/$name/ficshscript"
    for f in control rules copyright changelog; do
        ending=$2
        # One changelog for all, and one copyright file for every product under the MIT license.
        case $f$ending in changelog*) ending='' ;; copyright.keyring | copyright.libs) ending=.single ;; esac
        fill "$here/debian/$f$ending.in" '+%a, %d %b %Y %H:%M:%S +0000' >"$dir/debian/$name/debian/$f"
    done
    chmod 755 "$dir/debian/$name/debian/rules"
    printf '3.0 (quilt)\n' >"$dir/debian/$name/debian/source/format"
}

rpm_needs() { names "$rpm_target" "$1" needs 'Requires: %s\n'; }
rpm_wants() { names "$rpm_target" "$1" wants 'Recommends: %s\n'; }
rpm_about() { printf 'Summary: %s\n' "$(describe "$1")"; }
rpm_same() { printf 'Requires: %s = %%{version}-%%{release}\n' "$1"; }
rpm_app() {
    printf '%%package -n %s\n' "$1"; rpm_about "$1"; rpm_needs "$1"; rpm_wants "$1"
    printf '%%description -n %s\n%s\n\n' "$1" "$(more "$1")"
}
rpm_app_files() { printf '%%files -n %s\n' "$1"; rpm_files "$1"; }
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
rpm() { # SPEC
    for rpm_target in fedora openmandriva; do
        mkdir "$dir/$rpm_target"
        fill "$here/rpm/$1.spec.in" '+%a %b %d %Y' >"$dir/$rpm_target/$base.spec"
        cp "$dir/$name.tar.gz" "$out/$compiler.tar.gz" "$dir/$rpm_target/"
    done
}

# ---- Products ---------------------------------------------------------------
# source_of PRODUCT NAME PART   Sets dir, name, here and the versions. The recipes come with the packaging.
source_of() {
    product=$1 base=$2 main=$3
    dir=$out/$product
    rm -rf "$dir"
    mkdir -p "$dir/.work/libs"
    cp -R "$whole/$main" "$dir/.work/$main"
    if [ "$main" != desktop ]; then
        mkdir "$dir/.work/desktop"
        cp -R "$whole/desktop/packaging" "$dir/.work/desktop/"
    fi
    grep -E "^(desktop|$main) " "$whole/REVISIONS" >"$dir/.work/REVISIONS"
    lock=$dir/.work/$main/dependencies.lock
    if [ -f "$lock" ]; then
        rev=$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' "$lock")
        cp -R "$whole/libs/$rev" "$dir/.work/libs/"
        printf 'libs %s\n' "$rev" >>"$dir/.work/REVISIONS"
    fi
    newest_of desktop "$main"
    package_versions "$dir/.work" "$newest" "$main"
    name=$base-$version
    mv "$dir/.work" "$dir/$name"
    here=$dir/$name/desktop/packaging
    pack "$dir/$name.tar.gz" "$newest" "$dir" "$name"
}
for product in $products; do
    case $product in
    server | composite)
        source_of "$product" "lopix-$product" "$product"
        arch PKGBUILD.single.in
        debian "lopix-$product" .single
        rpm single ;;
    keyring)
        source_of keyring lopix-keyring keyring
        arch PKGBUILD.keyring.in
        cp "$here/arch/lopix-keyring-login.install" "$dir/arch/"
        debian lopix-keyring .keyring
        cp "$here"/debian/lopix-keyring-login.p* "$dir/debian/$name/debian/"
        rpm single ;;
    libs)
        source_of libs lopix-libs toolkit
        arch PKGBUILD.libs.in
        debian lopix-libs .libs
        rpm libs ;;
    desktop)
        source_of desktop lopix desktop
        arch PKGBUILD.in
        cp "$here/arch/lopix-desktop.install" "$dir/arch/"
        debian lopix ''
        cp "$here"/debian/lopix-desktop.p* "$dir/debian/$name/debian/"
        rpm lopix ;;
    apps)
        source_of apps lopix-apps apps
        arch PKGBUILD.apps.in
        debian lopix-apps .apps
        rpm lopix-apps ;;
    celest)
        source_of celest lopix-celest web
        arch PKGBUILD.celest.in
        debian lopix-celest .celest
        rpm celest ;;
    *) fail "no product $product: server, composite, keyring, desktop, apps, celest or libs" ;;
    esac
    printf '%-8s %s in %s\n' "$product" "$version" "$dir"
done
rm "$out/.times"
if [ "$selective" = 1 ]; then rm -rf "$work"; fi
