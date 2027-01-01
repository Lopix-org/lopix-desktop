#!/bin/sh
# Run with all seven Git checkouts and the release FICSH_ROOT.
# No distribution tools, engine download or installation are needed.
set -eu
export LC_ALL=C
cd "$(dirname "$0")/../.."
root=$(pwd)
ficsh=$(cd "${FICSH_ROOT:?}" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail() { echo "exports: $1" >&2; exit 1; }
unset LOPIX_SELECTIVE DESKTOP_REPO LOPIX_SERVER_REPO COMPOSITE_REPO LOPIX_LIBS_REPO \
    LOPIX_KEYRING_REPO LOPIX_APPS_REPO LOPIX_WEB_REPO

same_tree() {
    diff -r "$1" "$2"
    (cd "$1" && find . -printf '%P %y %m %l\n' | sort) >"$work/modes"
    (cd "$2" && find . -printf '%P %y %m %l\n' | sort) | cmp "$work/modes" -
}

if sh packaging/inputs.sh unknown >/dev/null 2>&1; then fail 'accepted unknown product'; fi
products='server composite keyring desktop apps celest libs'
sh packaging/sources.sh "$work/all" $products
whole=$work/all/$(cat "$work/all/current")
for part in server composite keyring desktop apps web toolkit; do
    grep -Eq "^$part [0-9a-f]{40}$" "$whole/REVISIONS" || fail "missing $part"
done

cp packaging/recipes.sh "$work/"
echo 'Product     Full tar    Compact tar (bytes, Celest uses an engine fixture)'
for product in $products; do
    case $product in
        server|composite|libs) siblings=lopix-$product ;;
        desktop|keyring) siblings='lopix-keyring lopix-libs' ;;
        apps) siblings='lopix-apps lopix-libs' ;;
        celest) siblings='lopix-web lopix-libs' ;;
    esac
    inputs=$(sh packaging/inputs.sh "$product")
    [ "$inputs" = "lopix-desktop $siblings" ] || fail "$product checkouts: $inputs"

    # Point every repository lookup into a directory containing only the
    # advertised inputs. For Server and Composite even lopix-libs is absent.
    repos=$work/$product
    mkdir "$repos"
    for repo in $inputs; do
        if [ "$repo" = lopix-desktop ]; then ln -s "$root" "$repos/$repo"
        else ln -s "$root/../$repo" "$repos/"; fi
    done
    out=$repos/out
    DESKTOP_REPO="$repos/lopix-desktop" LOPIX_LIBS_REPO="$repos/lopix-libs" \
        LOPIX_SELECTIVE=1 sh packaging/sources.sh "$out" "$product" >/dev/null
    [ ! -e "$out/current" ] && [ ! -e "$out/.work" ] || fail "$product left a combined tree"
    same_tree "$work/all/$product" "$out/$product"

    for dir in "$work/all/$product" "$out/$product"; do
        cp packaging/build.sh "$dir/"
        if [ -f packaging/native.sh ]; then cp packaging/native.sh "$dir/"
        else echo '# native verifier fixture' >"$dir/native.sh"; fi
        if [ "$product" = celest ]; then echo fixture >"$dir/ladybird-test.pkg.tar.zst"; fi
    done
    sh packaging/recipes.sh pack "$work/all" "$product" "$work/all.tar"
    sh packaging/recipes.sh pack "$out" "$product" "$work/recipes.tar"
    cmp "$work/all.tar" "$work/recipes.tar"
    tar -tf "$work/recipes.tar" >"$work/list"
    [ "$(grep -c '\.tar\.gz$' "$work/list")" = 2 ] || fail "$product duplicated archives"
    (cd "$work" && sh recipes.sh unpack recipes.tar restored)
    same_tree "$out/$product" "$work/restored/$product"
    full=$(tar -cf - -C "$out" "$product" | wc -c)
    compact=$(wc -c <"$work/recipes.tar")
    [ "$compact" -lt "$full" ] || fail "$product archive did not shrink"
    printf '%-10s %9d %14d\n' "$product" "$full" "$compact"
done

# A corrupt Debian input must not silently replace the published source.
set -- "$work/server/out/server"/debian/*.orig.tar.gz
echo broken >>"$1"
if sh packaging/recipes.sh pack "$work/server/out" server "$work/bad.tar" >/dev/null 2>&1; then
    fail 'accepted inconsistent source archives'
fi

# A mismatched committed pin must fail even if the working copy agrees.
bad=$work/mismatched
git init -q "$bad"
git -C ../lopix-keyring archive HEAD | tar -xf - -C "$bad"
printf 'LOPIX_LIBS_REV := %040d\n' 0 >"$bad/dependencies.lock"
git -C "$bad" add .
git -C "$bad" -c user.name=Test -c user.email=test@localhost -c core.hooksPath=/dev/null \
    commit --no-gpg-sign -qm 'Mismatched pin'
git show HEAD:dependencies.lock >"$bad/dependencies.lock"
for product in desktop keyring; do
    if LOPIX_KEYRING_REPO="$bad" LOPIX_SELECTIVE=1 sh packaging/sources.sh "$work/bad" "$product" 2>"$work/error"; then
        fail "$product accepted incompatible pins"
    fi
    grep -q 'desktop and keyring pin different' "$work/error"
done

# A stale executable beside the current library must fail even for products
# that happen to compile with an older language version.
mkdir -p "$work/previous/build"
ln -s "$ficsh/std" "$work/previous/"
cp "$ficsh/LICENSE.md" "$work/previous/"
cat >"$work/previous/build/ficshc" <<'OLD'
#!/bin/sh
echo 'ficshc 26.3.4.1 (test)'
OLD
chmod +x "$work/previous/build/ficshc"
if FICSH_ROOT="$work/previous" LOPIX_SELECTIVE=1 sh packaging/sources.sh "$work/bad" apps 2>"$work/error"; then
    fail 'accepted a stale compiler'
fi
grep -q 'expected 26.3.4.2' "$work/error"

mkdir "$work/kit"
ln -s "$ficsh/build" "$work/kit/"
cp -R "$ficsh/std" "$ficsh/LICENSE.md" "$work/kit/"
echo '// mismatched library' >>"$work/kit/std/gfx.fsc"
if FICSH_ROOT="$work/kit" LOPIX_SELECTIVE=1 sh packaging/sources.sh "$work/bad" server 2>"$work/error"; then
    fail 'accepted a mismatched standard library'
fi
grep -q 'does not match ficshc' "$work/error"
echo 'Selective exports, recipe archives and input checks passed'
