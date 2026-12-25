#!/bin/sh
# / verification: extract all three tarballs into a clean staging
# prefix, check checksums / versions / program manifest / file sets / no host
# paths or user names (including binaries) / no bad RPATH or unresolved
# libraries, audit every fn main entry point in src/ (FicshScript), then run
# every packaged program inside Bubblewrap against a private lopix-server
# (/server) with no host home or sibling source repos mounted. Never touches
# the host display, PAM, D-Bus, or audio.
set -eu

OUT=${OUT:-build/pkg}
SERVER=${SERVER:-../lopix-server/build/lopix-server}
TMPDIR=${TMPDIR:-/var/tmp}
FICSH_ROOT=${FICSH_ROOT:-$HOME/Desktop/FicshScript}
FICSHC=${FICSHC:-$(if [ -x "$FICSH_ROOT/build/ficshc" ]; then printf '%s' "$FICSH_ROOT/build/ficshc"; else printf 'ficshc'; fi)}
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
SERVER=$(abs "$SERVER")
FICSH_ROOT=$(abs "$FICSH_ROOT")
DESKTOP_REPO=$(abs "$DESKTOP_REPO")

fail() { printf 'verify: FAIL: %s\n' "$1" >&2; exit 1; }
pass() { printf 'verify: PASS: %s\n' "$1"; }

command -v bwrap >/dev/null 2>&1 || fail "bwrap not found"
command -v tar >/dev/null 2>&1 || fail "tar not found"
command -v sha256sum >/dev/null 2>&1 || fail "sha256sum not found"
[ -f "$SERVER" ] || fail "SERVER not found: $SERVER"
[ -f "$OUT/SHA256SUMS" ] || fail "missing $OUT/SHA256SUMS"
[ -f "$OUT/version-manifest.txt" ] || fail "missing $OUT/version-manifest.txt"
[ -x "$FICSHC" ] || fail "FICSHC not executable: $FICSHC"

# --- Checksums ---------------------------------------------------------------
(cd "$OUT" && sha256sum -c SHA256SUMS) || fail "SHA256SUMS verification failed"
pass "SHA256SUMS"

# --- Locate the three tarballs ----------------------------------------------
LIBS_TAR=$(sed -n 's/^lopix-libs .*file=\([^ ]*\) sha256=.*/\1/p' "$OUT/version-manifest.txt" | head -n 1)
COMP_TAR=$(sed -n 's/^lopix-composite .*file=\([^ ]*\) sha256=.*/\1/p' "$OUT/version-manifest.txt" | head -n 1)
DESKTOP_TAR=$(sed -n 's/^lopix-desktop .*file=\([^ ]*\) sha256=.*/\1/p' "$OUT/version-manifest.txt" | head -n 1)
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
DESKTOP_BINS="bin/lopix-wm bin/lopix-session bin/lopix-settings bin/lopix-shell bin/lopix-open-with bin/lopix-notifications bin/lopix-session-launcher bin/lopix-powerd bin/lopix-screenshot bin/lopix-locker bin/lopix-polkit-agent bin/lopix-screenshot-overlay bin/lopix-screen-share bin/lopix-keys bin/lopix-finder"
for f in share/lopix-libs/src share/lopix-libs/VERSION share/lopix-libs/manifest.toml \
         share/lopix-libs/README.md bin/lopix-composite $DESKTOP_BINS \
         share/lopix-composite/VERSION share/lopix-composite/manifest.toml share/lopix-composite/README.md \
         share/lopix-desktop/VERSION share/lopix-desktop/manifest.toml share/lopix-desktop/dependencies.lock share/lopix-desktop/README.md \
         share/lopix-desktop/programs.txt \
         share/lopix-desktop/session/lopix.desktop share/lopix-desktop/session/lopix-portals.conf \
         share/lopix-desktop/session/lopix-session.target \
         share/lopix-desktop/session/greetd.conf.example share/lopix-desktop/session/pam-greetd-keyring.example \
         share/lopix-desktop/session/pam-lopix-locker.example \
         share/lopix-desktop/session/lopix-screenshot-overlay.desktop.example; do
    [ -e "$STAGE/$f" ] || fail "staging prefix missing $f"
done
[ ! -e "$STAGE/share/lopix-desktop/session/lopix-polkit-agent.desktop.example" ] || fail "polkit agent autostart example must not be shipped (session supervises it)"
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

# --- Program manifest: every installed binary mapped to source + SHA-256 ----
PROGRAM_LINES=0
for b in $DESKTOP_BINS; do
    name=${b#bin/}
    grep -q "^$name " "$STAGE/share/lopix-desktop/programs.txt" || fail "programs.txt missing $name"
    PROGRAM_LINES=$((PROGRAM_LINES + 1))
done
while read -r name src sha; do
    [ -n "$name" ] || continue
    [ -x "$STAGE/bin/$name" ] || fail "programs.txt references missing binary $name"
    [ -f "$DESKTOP_REPO/$src" ] || fail "programs.txt source missing: $src"
    got=$(sha256sum "$STAGE/bin/$name" | cut -d' ' -f1)
    [ "$got" = "$sha" ] || fail "programs.txt SHA-256 mismatch for $name"
    grep -q "^program name=$name source=$src file=bin/$name sha256=$sha\$" "$OUT/version-manifest.txt" \
        || fail "version-manifest.txt missing program entry for $name"
done < "$STAGE/share/lopix-desktop/programs.txt"
[ "$(wc -l < "$STAGE/share/lopix-desktop/programs.txt")" -eq "$PROGRAM_LINES" ] \
    || fail "programs.txt has unexpected extra entries"
pass "programs.txt and version-manifest program SHA-256 entries ($PROGRAM_LINES programs)"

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

# --- No host/developer paths or user names in metadata or binaries ------------
USER_NAME=$(id -un 2>/dev/null || true)
USER_PATTERN=""
if [ -n "$USER_NAME" ] && [ "$USER_NAME" != "root" ] && [ "${#USER_NAME}" -ge 3 ]; then
    USER_PATTERN=$USER_NAME
fi
if grep -r -l -a -e '/home/' -e "$HOME" \
    ${USER_PATTERN:+-e "$USER_PATTERN"} \
    "$STAGE/share/lopix-libs/src" "$STAGE/share/lopix-libs/VERSION" \
    "$STAGE/share/lopix-libs/manifest.toml" "$STAGE/share/lopix-libs/README.md" \
    "$STAGE/share/lopix-composite" "$STAGE/share/lopix-desktop" \
    "$OUT/version-manifest.txt" "$OUT/SHA256SUMS" 2>/dev/null | grep -q .; then
    fail "host/developer path or user name found in manifests/metadata"
fi
for b in bin/lopix-composite $DESKTOP_BINS; do
    if grep -a -l -e '/home/' -e "$HOME" \
        ${USER_PATTERN:+-e "$USER_PATTERN"} "$STAGE/$b" 2>/dev/null | grep -q .; then
        fail "host/developer path or user name found in binary $b"
    fi
done
pass "no host/developer paths or user names in metadata or binaries"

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
# Shipped locker must be the real PAM locker, not the test mock locker.
if command -v readelf >/dev/null 2>&1; then
    readelf -d "$STAGE/bin/lopix-locker" 2>/dev/null | grep -q 'NEEDED.*libpam\.so\.0' \
        || fail "lopix-locker does not link libpam.so.0"
fi
grep -a -q 'usage: lopix-locker \[--pam-service NAME\] \[--user USER\] \[--ready-fd FD\]' "$STAGE/bin/lopix-locker" \
    || fail "lopix-locker missing real locker usage string"
if grep -a -q 'LOCKER_MODE' "$STAGE/bin/lopix-locker"; then
    fail "lopix-locker contains mock locker marker LOCKER_MODE"
fi
pass "readelf/ldd: no bad RPATH/RUNPATH, no unresolved libraries; real PAM locker"

# --- FicshScript audit: every src fn main packaged or explicitly excluded ----
mkdir -p "$STAGE/.test-bin"
"$FICSHC" -I "$FICSH_ROOT" --mem-warnings-as-errors --mem-strict-static \
    -Wmem-unchecked-alloc $FLAGS \
    "$DESKTOP_REPO/tests/packaging/programs.fsc" -o "$STAGE/.test-bin/programs" \
    || fail "compile packaging programs audit failed"
"$STAGE/.test-bin/programs" "$DESKTOP_REPO" \
    "$STAGE/share/lopix-desktop/programs.txt" \
    "$DESKTOP_REPO/tests/packaging/program-exclusions.txt" \
    || fail "program entry point audit failed"
pass "src fn main audit (packaged or excluded with reason)"

# --- FicshScript runtime smoke inside Bubblewrap -----------------------------
"$FICSHC" -I "$FICSH_ROOT" --mem-warnings-as-errors --mem-strict-static \
    -Wmem-unchecked-alloc $FLAGS \
    "$DESKTOP_REPO/tests/packaging/smoke.fsc" -o "$STAGE/.test-bin/smoke" \
    || fail "compile packaging smoke failed"

SMOKE="$STAGE/smoke.sh"
cat > "$SMOKE" <<'EOF'
#!/bin/sh
set -u
exec dbus-run-session -- /tests/smoke
EOF
chmod +x "$SMOKE"

timeout 150 bwrap --unshare-all --die-with-parent --new-session --clearenv \
    --ro-bind /usr /usr --ro-bind /etc /etc \
    --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib64 /lib64 \
    --dev /dev --proc /proc --tmpfs /tmp --perms 1777 \
    --dir /tmp/.X11-unix --dir /tmp/home \
    --setenv PATH /usr/bin:/bin --setenv HOME /tmp/home --setenv LANG C.UTF-8 \
    --setenv DISPLAY :91 --setenv XAUTHORITY /tmp/auth \
    --ro-bind "$SERVER" /server --ro-bind "$STAGE" /opt/lopix \
    --ro-bind "$STAGE/.test-bin" /tests \
    --ro-bind "$SMOKE" /smoke.sh \
    --chdir /tmp -- /bin/sh /smoke.sh || fail "Bubblewrap packaging smoke test failed"

pass "Bubblewrap private X11 smoke test (all 13 programs + locker ordering/auth)"
printf 'verify: ALL PASS (OUT=%s)\n' "$OUT"
