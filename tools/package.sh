#!/bin/sh
#  packaging: build three versioned tarballs from fresh git archive
# exports only. Never mutates any working tree. Desktop binaries are built
# only against the unpacked lopix-libs tarball (LOPIX_LIBS), never a sibling
# checkout. No host/developer paths are written into tarballs or manifests.
set -eu

OUT=${OUT:-build/pkg}
STAGE=${STAGE:-$OUT/stage}
FICSH_ROOT=${FICSH_ROOT:-$HOME/Desktop/FicshScript}
FICSHC=${FICSHC:-ficshc}
LOPIX_LIBS_REPO=${LOPIX_LIBS_REPO:-../lopix-libs}
COMPOSITE_REPO=${COMPOSITE_REPO:-../lopix-composite}
DESKTOP_REPO=${DESKTOP_REPO:-$PWD}
FLAGS=${FLAGS:--O2 --memory=fast}
case "$FLAGS" in
    fast) FLAGS='-O2 --memory=fast' ;;
    strict) FLAGS='-O2 --memory=strict' ;;
    full) FLAGS='-O2 --memory=full --no-proof-elision -g1' ;;
esac

abs() {
    case "$1" in
        /*) printf '%s\n' "$1" ;;
        *) printf '%s/%s\n' "$PWD" "$1" ;;
    esac
}
OUT=$(abs "$OUT")
STAGE=$(abs "$STAGE")
FICSH_ROOT=$(abs "$FICSH_ROOT")
LOPIX_LIBS_REPO=$(abs "$LOPIX_LIBS_REPO")
COMPOSITE_REPO=$(abs "$COMPOSITE_REPO")
DESKTOP_REPO=$(abs "$DESKTOP_REPO")

fail() { printf 'package: %s\n' "$1" >&2; exit 1; }

command -v git >/dev/null 2>&1 || fail "git not found"
command -v tar >/dev/null 2>&1 || fail "tar not found"
command -v sha256sum >/dev/null 2>&1 || fail "sha256sum not found"
[ -f "$DESKTOP_REPO/dependencies.lock" ] || fail "dependencies.lock not found in $DESKTOP_REPO"
[ -d "$LOPIX_LIBS_REPO/.git" ] || fail "LOPIX_LIBS_REPO is not a git checkout"
[ -d "$COMPOSITE_REPO/.git" ] || fail "COMPOSITE_REPO is not a git checkout"
[ -x "$FICSHC" ] || [ "$FICSHC" = "ficshc" ] || fail "FICSHC not executable: $FICSHC"

# Pinned libs revision (full SHA) from dependencies.lock.
PINNED=$(sed -n 's/^LOPIX_LIBS_REV[[:space:]]*:= *//p' "$DESKTOP_REPO/dependencies.lock" | head -n 1)
case "$PINNED" in
    *[!0-9a-f]* | "") fail "invalid LOPIX_LIBS_REV in dependencies.lock" ;;
esac
[ "${#PINNED}" -eq 40 ] || fail "LOPIX_LIBS_REV must be a full 40-char SHA"
LIBS_REV7=$(printf '%s' "$PINNED" | cut -c1-7)

case "$OUT" in
    "" | "/" | "$HOME" | "." | "..") fail "refusing unsafe OUT directory: '$OUT'" ;;
esac
rm -rf "$OUT"
mkdir -p "$OUT" "$STAGE"

# --- lopix-libs: pinned revision export, source only -------------------------
mkdir -p "$STAGE/libs-src"
git -C "$LOPIX_LIBS_REPO" archive --format=tar "$PINNED" src VERSION manifest.toml README.md \
    | tar -xf - -C "$STAGE/libs-src"
[ -d "$STAGE/libs-src/src" ] || fail "libs export missing src/"
[ -f "$STAGE/libs-src/VERSION" ] || fail "libs export missing VERSION"
[ -f "$STAGE/libs-src/manifest.toml" ] || fail "libs export missing manifest.toml"
[ -f "$STAGE/libs-src/README.md" ] || fail "libs export missing README.md"
LIBS_VER=$(head -n 1 "$STAGE/libs-src/VERSION" | tr -d '[:space:]')
[ -n "$LIBS_VER" ] || fail "empty libs VERSION"
LIBS_TAR="lopix-libs-$LIBS_VER-$LIBS_REV7.tar.gz"
tar --sort=name --owner=0 --group=0 --mtime='1970-01-01 00:00:00' -czf "$OUT/$LIBS_TAR" \
    -C "$STAGE/libs-src" src VERSION manifest.toml README.md

# Unpack the libs tarball; desktop builds use ONLY this unpacked tree.
mkdir -p "$STAGE/libs-unpacked"
tar -xzf "$OUT/$LIBS_TAR" -C "$STAGE/libs-unpacked"
[ -d "$STAGE/libs-unpacked/src" ] || fail "unpacked libs missing src/"

# --- lopix-composite: fresh HEAD export, compiled ---------------------------
mkdir -p "$STAGE/composite-src"
git -C "$COMPOSITE_REPO" archive --format=tar HEAD | tar -xf - -C "$STAGE/composite-src"
[ -f "$STAGE/composite-src/VERSION" ] || fail "composite export missing VERSION"
[ -f "$STAGE/composite-src/manifest.toml" ] || fail "composite export missing manifest.toml"
[ -f "$STAGE/composite-src/README.md" ] || fail "composite export missing README.md"
[ -f "$STAGE/composite-src/src/main.fsc" ] || fail "composite export missing src/main.fsc"
COMP_VER=$(head -n 1 "$STAGE/composite-src/VERSION" | tr -d '[:space:]')
[ -n "$COMP_VER" ] || fail "empty composite VERSION"
COMP_REV7=$(git -C "$COMPOSITE_REPO" rev-parse --short=7 HEAD)
COMP_TAR="lopix-composite-$COMP_VER-$COMP_REV7.tar.gz"

rm -rf "$STAGE/composite-src/build"
mkdir -p "$STAGE/composite-src/build"
# Mirror composite Makefile flags (audit flags + FLAGS); FLAGS carries
# -O2 --memory=fast|strict|full.
"$FICSHC" -I "$STAGE/composite-src/src" --mem-warnings-as-errors \
    --mem-strict-static -Wmem-unchecked-alloc $FLAGS \
    "$STAGE/composite-src/src/main.fsc" -o "$STAGE/composite-src/build/lopix-composite"
[ -x "$STAGE/composite-src/build/lopix-composite" ] || fail "composite build failed"

mkdir -p "$STAGE/composite-pkg/bin" "$STAGE/composite-pkg/share/lopix-composite"
cp "$STAGE/composite-src/build/lopix-composite" "$STAGE/composite-pkg/bin/lopix-composite"
cp "$STAGE/composite-src/VERSION" "$STAGE/composite-src/manifest.toml" \
    "$STAGE/composite-src/README.md" "$STAGE/composite-pkg/share/lopix-composite/"
tar --sort=name --owner=0 --group=0 --mtime='1970-01-01 00:00:00' -czf "$OUT/$COMP_TAR" \
    -C "$STAGE/composite-pkg" bin share

# --- lopix-desktop: fresh export, built only against unpacked libs ---------
mkdir -p "$STAGE/desktop-src"
if [ -d "$DESKTOP_REPO/.git" ]; then
    git -C "$DESKTOP_REPO" archive --format=tar HEAD | tar -xf - -C "$STAGE/desktop-src"
    DESKTOP_REV7=$(git -C "$DESKTOP_REPO" rev-parse --short=7 HEAD)
else
    # Already a git archive export (no .git): copy it, excluding build/.
    tar --exclude=build --exclude=.git -cf - -C "$DESKTOP_REPO" . \
        | tar -xf - -C "$STAGE/desktop-src"
    DESKTOP_REV7=${DESKTOP_REV:-unknown}
fi
[ -f "$STAGE/desktop-src/VERSION" ] || fail "desktop export missing VERSION"
[ -f "$STAGE/desktop-src/manifest.toml" ] || fail "desktop export missing manifest.toml"
[ -f "$STAGE/desktop-src/dependencies.lock" ] || fail "desktop export missing dependencies.lock"
[ -f "$STAGE/desktop-src/README.md" ] || fail "desktop export missing README.md"
DESKTOP_VER=$(head -n 1 "$STAGE/desktop-src/VERSION" | tr -d '[:space:]')
[ -n "$DESKTOP_VER" ] || fail "empty desktop VERSION"
DESKTOP_TAR="lopix-desktop-$DESKTOP_VER-$DESKTOP_REV7.tar.gz"

rm -rf "$STAGE/desktop-src/build"
make -C "$STAGE/desktop-src" -B -f Makefile \
    FICSH_ROOT="$FICSH_ROOT" FICSHC="$FICSHC" \
    LOPIX_LIBS="$STAGE/libs-unpacked" FLAGS="$FLAGS" \
    build/lopix-wm build/lopix-session build/lopix-settings build/lopix-shell build/lopix-open-with
make -C "$STAGE/desktop-src" -f notifications.mk \
    FICSH_ROOT="$FICSH_ROOT" FICSHC="$FICSHC" \
    LOPIX_LIBS="$STAGE/libs-unpacked" FLAGS="$FLAGS" \
    build/lopix-notifications
make -C "$STAGE/desktop-src" -f session-launcher.mk \
    FICSH_ROOT="$FICSH_ROOT" FICSHC="$FICSHC" \
    LOPIX_LIBS="$STAGE/libs-unpacked" FLAGS="$FLAGS" \
    build/lopix-session-launcher
make -C "$STAGE/desktop-src" -f power-daemon.mk \
    FICSH_ROOT="$FICSH_ROOT" FICSHC="$FICSHC" \
    LOPIX_LIBS="$STAGE/libs-unpacked" FLAGS="$FLAGS" \
    build/lopix-powerd
make -C "$STAGE/desktop-src" -f screenshot-tool.mk \
    FICSH_ROOT="$FICSH_ROOT" FICSHC="$FICSHC" \
    LOPIX_LIBS="$STAGE/libs-unpacked" FLAGS="$FLAGS" \
    build/lopix-screenshot
DESKTOP_BINS="lopix-wm lopix-session lopix-settings lopix-shell lopix-open-with lopix-notifications lopix-session-launcher lopix-powerd lopix-screenshot"
for b in $DESKTOP_BINS; do
    [ -x "$STAGE/desktop-src/build/$b" ] || fail "desktop build missing $b"
done

mkdir -p "$STAGE/desktop-pkg/bin" "$STAGE/desktop-pkg/share/lopix-desktop"
for b in $DESKTOP_BINS; do
    cp "$STAGE/desktop-src/build/$b" "$STAGE/desktop-pkg/bin/"
done
cp "$STAGE/desktop-src/VERSION" "$STAGE/desktop-src/manifest.toml" \
    "$STAGE/desktop-src/dependencies.lock" "$STAGE/desktop-src/README.md" \
    "$STAGE/desktop-pkg/share/lopix-desktop/"
if [ -d "$STAGE/desktop-src/themes" ]; then
    cp -r "$STAGE/desktop-src/themes" "$STAGE/desktop-pkg/share/lopix-desktop/themes"
fi
if [ -d "$STAGE/desktop-src/session" ]; then
    cp -r "$STAGE/desktop-src/session" "$STAGE/desktop-pkg/share/lopix-desktop/session"
fi
tar --sort=name --owner=0 --group=0 --mtime='1970-01-01 00:00:00' -czf "$OUT/$DESKTOP_TAR" \
    -C "$STAGE/desktop-pkg" bin share

# --- Checksums + version manifest (relative names only, no host paths) -----
cd "$OUT"
sha256sum "$LIBS_TAR" "$COMP_TAR" "$DESKTOP_TAR" > SHA256SUMS
{
    printf 'lopix-libs version=%s revision=%s file=%s sha256=%s\n' \
        "$LIBS_VER" "$LIBS_REV7" "$LIBS_TAR" "$(sha256sum "$LIBS_TAR" | cut -d' ' -f1)"
    printf 'lopix-composite version=%s revision=%s file=%s sha256=%s\n' \
        "$COMP_VER" "$COMP_REV7" "$COMP_TAR" "$(sha256sum "$COMP_TAR" | cut -d' ' -f1)"
    printf 'lopix-desktop version=%s revision=%s file=%s sha256=%s\n' \
        "$DESKTOP_VER" "$DESKTOP_REV7" "$DESKTOP_TAR" "$(sha256sum "$DESKTOP_TAR" | cut -d' ' -f1)"
} > version-manifest.txt

printf 'built: %s\nbuilt: %s\nbuilt: %s\n' "$LIBS_TAR" "$COMP_TAR" "$DESKTOP_TAR"
printf 'checksums: %s\nmanifest: %s\n' "$OUT/SHA256SUMS" "$OUT/version-manifest.txt"
