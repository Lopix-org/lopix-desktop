#!/bin/sh
#  verification: extract all three tarballs into a clean staging
# prefix, check checksums / versions / file sets / no host paths / no
# bad RPATH or unresolved libraries, then smoke-test inside Bubblewrap
# against a private lopix-server (/server) with no host home or sibling
# source repos mounted. Never touches the host display or audio.
set -eu

OUT=${OUT:-build/pkg}
SERVER=${SERVER:-../lopix-server/build/lopix-server}
TMPDIR=${TMPDIR:-/var/tmp}

abs() {
    case "$1" in
        /*) printf '%s\n' "$1" ;;
        *) printf '%s/%s\n' "$PWD" "$1" ;;
    esac
}
OUT=$(abs "$OUT")
SERVER=$(abs "$SERVER")

fail() { printf 'verify: FAIL: %s\n' "$1" >&2; exit 1; }
pass() { printf 'verify: PASS: %s\n' "$1"; }

command -v bwrap >/dev/null 2>&1 || fail "bwrap not found"
command -v tar >/dev/null 2>&1 || fail "tar not found"
command -v sha256sum >/dev/null 2>&1 || fail "sha256sum not found"
[ -f "$SERVER" ] || fail "SERVER not found: $SERVER"
[ -f "$OUT/SHA256SUMS" ] || fail "missing $OUT/SHA256SUMS"
[ -f "$OUT/version-manifest.txt" ] || fail "missing $OUT/version-manifest.txt"

# --- Checksums ---------------------------------------------------------------
(cd "$OUT" && sha256sum -c SHA256SUMS) || fail "SHA256SUMS verification failed"
pass "SHA256SUMS"

# --- Locate the three tarballs ----------------------------------------------
LIBS_TAR=$(sed -n 's/.*file=\([^ ]*\) sha256=.*/\1/p' "$OUT/version-manifest.txt" | head -n 1)
COMP_TAR=$(sed -n 's/.*file=\([^ ]*\) sha256=.*/\1/p' "$OUT/version-manifest.txt" | sed -n '2p')
DESKTOP_TAR=$(sed -n 's/.*file=\([^ ]*\) sha256=.*/\1/p' "$OUT/version-manifest.txt" | sed -n '3p')
[ -n "$LIBS_TAR" ] && [ -n "$COMP_TAR" ] && [ -n "$DESKTOP_TAR" ] \
    || fail "version-manifest.txt does not list three tarballs"
[ -f "$OUT/$LIBS_TAR" ] || fail "missing tarball $LIBS_TAR"
[ -f "$OUT/$COMP_TAR" ] || fail "missing tarball $COMP_TAR"
[ -f "$OUT/$DESKTOP_TAR" ] || fail "missing tarball $DESKTOP_TAR"
pass "version-manifest lists three tarballs"

# --- Clean staging prefix under /var/tmp ------------------------------------
STAGE=$(mktemp -d "$TMPDIR/lopix-pkg-verify.XXXXXX")
trap 'rm -rf "$STAGE"' EXIT INT TERM
mkdir -p "$STAGE/share/lopix-libs"
tar -xzf "$OUT/$LIBS_TAR" -C "$STAGE/share/lopix-libs"
tar -xzf "$OUT/$COMP_TAR" -C "$STAGE"
tar -xzf "$OUT/$DESKTOP_TAR" -C "$STAGE"

# --- Expected file set (zero colliding paths across packages) ----------------
DESKTOP_BINS="bin/lopix-wm bin/lopix-session bin/lopix-settings bin/lopix-shell bin/lopix-open-with bin/lopix-notifications bin/lopix-session-launcher bin/lopix-powerd bin/lopix-screenshot"
for f in share/lopix-libs/src share/lopix-libs/VERSION share/lopix-libs/manifest.toml \
         share/lopix-libs/README.md bin/lopix-composite $DESKTOP_BINS \
         share/lopix-composite/VERSION share/lopix-composite/manifest.toml share/lopix-composite/README.md \
         share/lopix-desktop/VERSION share/lopix-desktop/manifest.toml share/lopix-desktop/dependencies.lock share/lopix-desktop/README.md \
         share/lopix-desktop/session/lopix.desktop share/lopix-desktop/session/lopix-portals.conf share/lopix-desktop/session/greetd.conf.example; do
    [ -e "$STAGE/$f" ] || fail "staging prefix missing $f"
done
[ -d "$STAGE/share/lopix-libs/src" ] || fail "libs src/ is not a directory"
for b in bin/lopix-composite $DESKTOP_BINS; do
    [ -x "$STAGE/$b" ] || fail "binary not executable: $b"
done
if tar -tzf "$OUT/$DESKTOP_TAR" | grep -q '^share/lopix-desktop/themes/'; then
    [ -d "$STAGE/share/lopix-desktop/themes" ] || fail "desktop tarball lists themes/ but staging has none"
fi
# Ensure composite and desktop tarballs share no file paths (only bin/ and share/ dirs).
DUP=$( { tar -tzf "$OUT/$COMP_TAR"; tar -tzf "$OUT/$DESKTOP_TAR"; } | grep -v '/$' | sort | uniq -d )
[ -z "$DUP" ] || fail "colliding files between composite and desktop tarballs: $DUP"
pass "expected file set (zero collisions)"

# --- Tarball listings: no absolute or parent paths ---------------------------
for t in "$LIBS_TAR" "$COMP_TAR" "$DESKTOP_TAR"; do
    if tar -tzf "$OUT/$t" | grep -q '^/\|^.*\.\./'; then
        fail "tarball $t contains absolute or parent paths"
    fi
done
pass "tarball listings are relative"

# --- Version / manifest fields ----------------------------------------------
grep -q '^lopix-libs ' "$OUT/version-manifest.txt" || fail "manifest missing lopix-libs"
grep -q '^lopix-composite ' "$OUT/version-manifest.txt" || fail "manifest missing lopix-composite"
grep -q '^lopix-desktop ' "$OUT/version-manifest.txt" || fail "manifest missing lopix-desktop"
for pair in "share/lopix-libs/VERSION share/lopix-libs/manifest.toml" \
            "share/lopix-desktop/VERSION share/lopix-desktop/manifest.toml"; do
    set -- $pair
    v=$(head -n 1 "$STAGE/$1" | tr -d '[:space:]')
    grep -q "version = \"$v\"" "$STAGE/$2" || fail "$2 does not declare version $v"
done
grep -q '^name = "lopix-desktop"' "$STAGE/share/lopix-desktop/manifest.toml" || fail "desktop manifest name mismatch"
cv=$(head -n 1 "$STAGE/share/lopix-composite/VERSION" | tr -d '[:space:]')
grep -q "version = \"$cv\"" "$STAGE/share/lopix-composite/manifest.toml" || fail "composite manifest does not declare version $cv"
grep -q '^name = "lopix-composite"' "$STAGE/share/lopix-composite/manifest.toml" || fail "composite manifest name mismatch"
pass "version/manifest fields"

# --- No host/developer paths in manifests/metadata (text files only) ---------
# Binaries embed compiler source paths; runtime paths are checked via
# readelf/ldd below. Metadata and source trees must be path-free.
if grep -r -l -e '/home/' -e 'local-build-root' \
    "$STAGE/share/lopix-libs/src" "$STAGE/share/lopix-libs/VERSION" \
    "$STAGE/share/lopix-libs/manifest.toml" "$STAGE/share/lopix-libs/README.md" \
    "$STAGE/share/lopix-composite" "$STAGE/share/lopix-desktop" \
    "$OUT/version-manifest.txt" "$OUT/SHA256SUMS" 2>/dev/null | grep -q .; then
    fail "host/developer path found in manifests/metadata"
fi
pass "no /home/ or local-build-root strings in manifests/metadata"

# --- Library / RPATH checks --------------------------------------------------
for b in bin/lopix-composite $DESKTOP_BINS; do
    if command -v readelf >/dev/null 2>&1; then
        if readelf -d "$STAGE/$b" 2>/dev/null | grep -E 'RPATH|RUNPATH' | grep -q -e '/home' -e 'Desktop' -e 'lopix-composite' -e 'lopix-libs' -e 'lopix-server'; then
            fail "$b has RPATH/RUNPATH pointing at a host/sibling path"
        fi
    fi
    if command -v ldd >/dev/null 2>&1; then
        if ldd "$STAGE/$b" 2>&1 | grep -q 'not found\|cannot find'; then
            fail "$b has unresolved shared libraries"
        fi
    fi
done
pass "readelf/ldd: no bad RPATH/RUNPATH, no unresolved libraries"

# --- Bubblewrap smoke test ---------------------------------------------------
# Smoke script runs only inside bwrap: private server on :91, then the
# staged binaries. No host home, no sibling repos, no host display.
SMOKE="$STAGE/smoke.sh"
cat > "$SMOKE" <<'EOF'
#!/bin/sh
set -u
fail() { printf 'smoke: FAIL: %s\n' "$1" >&2; exit 1; }
# Start the private server (read-only /server bind).
/server :91 --headless --width 800 --height 600 --auth-out /tmp/auth &
server_pid=$!
i=0
while [ $i -lt 50 ]; do
    [ -S /tmp/.X11-unix/X91 ] && [ -f /tmp/auth ] && break
    sleep 0.1; i=$((i + 1))
done
[ -S /tmp/.X11-unix/X91 ] || fail "private server socket did not appear"
[ -f /tmp/auth ] || fail "private server auth file did not appear"
# Composite: --version needs no display; live -n must answer --query with 0.
out=$(/opt/lopix/bin/lopix-composite --version 2>&1) || fail "lopix-composite --version failed"
/opt/lopix/bin/lopix-composite -n --display :91 >/tmp/comp.log 2>&1 &
comp_pid=$!
i=0
comp_ok=0
while [ $i -lt 30 ]; do
    if /opt/lopix/bin/lopix-composite --query --display :91 >/dev/null 2>&1; then
        comp_ok=1; break
    fi
    sleep 0.1; i=$((i + 1))
done
[ "$comp_ok" = 1 ] || fail "lopix-composite did not answer --query on :91"
# WM and shell: must stay alive until timeout kills them (124).
timeout 3 /opt/lopix/bin/lopix-wm >/tmp/wm.log 2>&1; rc=$?
[ "$rc" = 124 ] || fail "lopix-wm exited unexpectedly ($rc)"
timeout 3 /opt/lopix/bin/lopix-shell >/tmp/shell.log 2>&1; rc=$?
[ "$rc" = 124 ] || fail "lopix-shell exited unexpectedly ($rc)"
kill "$comp_pid" 2>/dev/null || true
wait "$comp_pid" 2>/dev/null || true
# Settings/session: documented usage exits prove the binaries run cleanly.
rc=0; /opt/lopix/bin/lopix-settings --open bogus >/dev/null 2>&1 || rc=$?
[ "$rc" = 2 ] || fail "lopix-settings --open bogus exited $rc (expected 2)"
rc=0; /opt/lopix/bin/lopix-session --bogus >/dev/null 2>&1 || rc=$?
[ "$rc" = 1 ] || fail "lopix-session --bogus exited $rc (expected 1)"
/opt/lopix/bin/lopix-powerd --help >/dev/null 2>&1 || fail "lopix-powerd --help failed"
/opt/lopix/bin/lopix-session-launcher --help >/dev/null 2>&1 || fail "lopix-session-launcher --help failed"
/opt/lopix/bin/lopix-screenshot --help >/dev/null 2>&1 || fail "lopix-screenshot --help failed"
kill "$server_pid" 2>/dev/null || true
wait "$server_pid" 2>/dev/null || true
printf 'smoke: PASS\n'
EOF
chmod +x "$SMOKE"

bwrap --unshare-all --die-with-parent --new-session --clearenv \
    --ro-bind /usr /usr --ro-bind /etc /etc \
    --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib64 /lib64 \
    --dev /dev --proc /proc --tmpfs /tmp --perms 1777 \
    --dir /tmp/.X11-unix --dir /tmp/home \
    --setenv PATH /usr/bin:/bin --setenv HOME /tmp/home --setenv LANG C.UTF-8 \
    --setenv DISPLAY :91 --setenv XAUTHORITY /tmp/auth \
    --ro-bind "$SERVER" /server --ro-bind "$STAGE" /opt/lopix \
    --ro-bind "$SMOKE" /smoke.sh \
    --chdir /tmp -- /bin/sh /smoke.sh || fail "Bubblewrap smoke test failed"

pass "Bubblewrap private X11 smoke test"
printf 'verify: ALL PASS (OUT=%s)\n' "$OUT"
