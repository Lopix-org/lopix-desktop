#!/usr/bin/env python3
import os
import shutil
import subprocess
import sys
import time

SERVER = "/server"
PROBE = "/build/app-portal-probe"
SESSION_BIN = "/build/lopix-session"
CONF_SRC = "/lopix-portals.conf"
SETTINGS_PORTAL_SRC = "/lopix-settings.portal"
XAUTH = "/tmp/pi.auth"
DISP = ":91"
CFG_HOME = "/tmp/pi-xdg"
RT_DIR = "/tmp/pi-rt"
PORTAL_DIR = "/tmp/pi-portals"
PORTAL_BIN = "/usr/lib/xdg-desktop-portal"
GTK_BACKEND = "/usr/lib/xdg-desktop-portal-gtk"

IFACES = [
    "org.freedesktop.portal.FileChooser",
    "org.freedesktop.portal.OpenURI",
    "org.freedesktop.portal.Settings",
    "org.freedesktop.portal.Notification",
    "org.freedesktop.portal.Inhibit",
    "org.freedesktop.portal.Print",
    "org.freedesktop.portal.Screenshot",
    "org.freedesktop.portal.ScreenCast",
    "org.freedesktop.portal.GlobalShortcuts",
    "org.freedesktop.portal.Background",
]


def stop_proc(p):
    if p is not None and p.poll() is None:
        p.terminate()
        try:
            p.wait(timeout=3)
        except subprocess.TimeoutExpired:
            p.kill()
            p.wait()


def portal_env():
    env = dict(os.environ)
    env["DISPLAY"] = DISP
    env["XAUTHORITY"] = XAUTH
    env["XDG_CONFIG_HOME"] = CFG_HOME
    env["XDG_RUNTIME_DIR"] = RT_DIR
    env["XDG_DESKTOP_PORTAL_DIR"] = PORTAL_DIR
    env["XDG_CURRENT_DESKTOP"] = "LOPIX"
    env["XDG_SESSION_TYPE"] = "x11"
    env["GDK_BACKEND"] = "x11"
    return env


def dbus_get_prop(iface, prop, env):
    r = subprocess.run(
        [
            "dbus-send", "--session", "--print-reply",
            "--dest=org.freedesktop.portal.Desktop",
            "/org/freedesktop/portal/desktop",
            "org.freedesktop.DBus.Properties.Get",
            f"string:{iface}", f"string:{prop}",
        ],
        env=env, capture_output=True, text=True, timeout=5,
    )
    if r.returncode != 0:
        return None
    for line in r.stdout.splitlines():
        if "uint32" in line:
            parts = line.strip().split()
            if parts:
                return parts[-1]
    return r.stdout.strip()


def dbus_wait_owner(name, env, timeout=5.0):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        r = subprocess.run(
            [
                "dbus-send", "--session", "--print-reply",
                "--dest=org.freedesktop.DBus",
                "/org/freedesktop/DBus",
                "org.freedesktop.DBus.NameHasOwner",
                f"string:{name}",
            ],
            env=env, capture_output=True, text=True, timeout=3,
        )
        if r.returncode == 0 and "boolean true" in r.stdout:
            return True
        time.sleep(0.1)
    return False


def main():
    os.makedirs(os.path.join(CFG_HOME, "xdg-desktop-portal"), exist_ok=True)
    os.makedirs(os.path.join(CFG_HOME, "lopix"), exist_ok=True)
    os.makedirs(RT_DIR, mode=0o700, exist_ok=True)
    os.makedirs(PORTAL_DIR, exist_ok=True)
    shutil.copyfile(CONF_SRC, os.path.join(CFG_HOME, "xdg-desktop-portal", "lopix-portals.conf"))
    if os.path.exists("/usr/share/xdg-desktop-portal/portals/gtk.portal"):
        shutil.copyfile("/usr/share/xdg-desktop-portal/portals/gtk.portal", os.path.join(PORTAL_DIR, "gtk.portal"))
    shutil.copyfile(SETTINGS_PORTAL_SRC, os.path.join(PORTAL_DIR, "lopix-settings.portal"))
    with open(os.path.join(CFG_HOME, "lopix", "app-appearance.conf"), "w", encoding="utf-8") as f:
        f.write("icon_theme=Papirus-Dark\n")
    # Also disable systemd activation side effects in private bus.
    env = portal_env()

    passed = 0
    failed = 0

    def check(cond, msg):
        nonlocal passed, failed
        if cond:
            passed += 1
            print(f"  [PASS] {msg}")
        else:
            failed += 1
            print(f"  [FAIL] {msg}")

    # 1. Missing backend case (zero xdg-desktop-portal running).
    r_abs = subprocess.run([PROBE, "absent"], env=env, capture_output=True, text=True, timeout=15)
    check(r_abs.returncode == 0 and "PASS absent_backend" in r_abs.stdout, f"missing backend handled (rc={r_abs.returncode})")
    if r_abs.returncode != 0:
        print(r_abs.stdout, r_abs.stderr)

    # 2. Live real xdg-desktop-portal + xdg-desktop-portal-gtk on headless :91.
    try:
        os.unlink(XAUTH)
    except FileNotFoundError:
        pass
    srv = subprocess.Popen(
        [SERVER, DISP, "--headless", "--auth-out", XAUTH, "--software", "--width", "800", "--height", "600"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE,
    )
    gtk_p = None
    xdp_p = None
    sess_p = None
    try:
        for _ in range(40):
            if os.path.exists(f"/tmp/.X11-unix/X{DISP[1:]}") and os.path.exists(XAUTH) and os.path.getsize(XAUTH) > 0:
                break
            time.sleep(0.1)

        # Start lopix-session BEFORE xdg-desktop-portal (default env, no opt-in)
        # and verify it does NOT claim org.freedesktop.portal.Desktop.
        sess_p = subprocess.Popen([SESSION_BIN, "--preferences-only"], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        check(dbus_wait_owner("org.lopix.Session1", env, 5.0), "lopix-session registered org.lopix.Session1")
        check(dbus_wait_owner("org.freedesktop.impl.portal.desktop.lopix-settings", env, 5.0), "lopix-session registered lopix-settings portal backend")
        check(not dbus_wait_owner("org.freedesktop.portal.Desktop", env, 0.5), "lopix-session leaves org.freedesktop.portal.Desktop unowned")

        # Start GTK backend first, then portal frontend.
        gtk_p = subprocess.Popen([GTK_BACKEND], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        check(dbus_wait_owner("org.freedesktop.impl.portal.desktop.gtk", env, 5.0), "xdg-desktop-portal-gtk registered")
        xdp_p = subprocess.Popen([PORTAL_BIN], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        xdp_up = dbus_wait_owner("org.freedesktop.portal.Desktop", env, 6.0)
        check(xdp_up, "xdg-desktop-portal registered with lopix-portals.conf")
        check(sess_p.poll() is None, "lopix-session stayed alive alongside xdg-desktop-portal")
        if not xdp_up:
            print("GTK_ERR:", gtk_p.stderr.read().decode("utf-8", "replace")[:800] if gtk_p.poll() is not None else "(running)")
            print("XDP_ERR:", xdp_p.stderr.read().decode("utf-8", "replace")[:800] if xdp_p.poll() is not None else "(running)")
            sys.exit(1)

        # 3. Record interface support matrix.
        print("  SUPPORT MATRIX:")
        supported = {}
        for iface in IFACES:
            v = dbus_get_prop(iface, "version", env)
            supported[iface] = v
            print(f"    {iface} = {v or 'unsupported'}")
        check(supported.get("org.freedesktop.portal.FileChooser") is not None, "FileChooser exposed by gtk backend")
        check(supported.get("org.freedesktop.portal.OpenURI") is not None, "OpenURI exposed by portal")
        check(supported.get("org.freedesktop.portal.Settings") is not None, "Settings exposed by gtk backend")

        # 4. Theme lookup via real xdg-desktop-portal routed to lopix-settings backend.
        r_th = subprocess.run(
            [
                "dbus-send", "--session", "--print-reply",
                "--dest=org.freedesktop.portal.Desktop",
                "/org/freedesktop/portal/desktop",
                "org.freedesktop.portal.Settings.ReadOne",
                "string:org.freedesktop.appearance",
                "string:color-scheme",
            ],
            env=env, capture_output=True, text=True, timeout=5,
        )
        check(r_th.returncode == 0 and "variant" in r_th.stdout and "uint32 1" in r_th.stdout, f"Settings.ReadOne(color-scheme=1) rc={r_th.returncode}")
        print("    color-scheme reply:", " ".join(r_th.stdout.strip().splitlines()))

        r_ic = subprocess.run(
            [
                "dbus-send", "--session", "--print-reply",
                "--dest=org.freedesktop.portal.Desktop",
                "/org/freedesktop/portal/desktop",
                "org.freedesktop.portal.Settings.ReadOne",
                "string:org.gnome.desktop.interface",
                "string:icon-theme",
            ],
            env=env, capture_output=True, text=True, timeout=5,
        )
        check(r_ic.returncode == 0 and '"Papirus-Dark"' in r_ic.stdout, f"Settings.ReadOne(gnome icon-theme=Papirus-Dark) rc={r_ic.returncode}")

        r_kde = subprocess.run(
            [
                "dbus-send", "--session", "--print-reply",
                "--dest=org.freedesktop.portal.Desktop",
                "/org/freedesktop/portal/desktop",
                "org.freedesktop.portal.Settings.ReadOne",
                "string:org.kde.kdeglobals.Icons",
                "string:Theme",
            ],
            env=env, capture_output=True, text=True, timeout=5,
        )
        check(r_kde.returncode == 0 and '"Papirus-Dark"' in r_kde.stdout, f"Settings.ReadOne(kde Theme=Papirus-Dark) rc={r_kde.returncode}")

        r_all = subprocess.run(
            [
                "dbus-send", "--session", "--print-reply",
                "--dest=org.freedesktop.portal.Desktop",
                "/org/freedesktop/portal/desktop",
                "org.freedesktop.portal.Settings.ReadAll",
                "array:string:org.freedesktop.*,org.unknown.namespace",
            ],
            env=env, capture_output=True, text=True, timeout=5,
        )
        check(r_all.returncode == 0 and "accent-color" in r_all.stdout and "contrast" in r_all.stdout and "reduced-motion" in r_all.stdout, f"Settings.ReadAll(glob + unknown) rc={r_all.returncode}")

        # 5. Exercise lopix.service.portal_client live (probe, bad URI reject, OpenFile, Request.Close cancel).
        r_live = subprocess.run([PROBE, "live"], env=env, capture_output=True, text=True, timeout=20)
        for line in r_live.stdout.splitlines():
            print("    " + line)
        if r_live.stderr.strip():
            print("    STDERR:", r_live.stderr.strip())
        check(r_live.returncode == 0 and "PASS live_portal_ok" in r_live.stdout, f"portal_client live probe/open/cancel (rc={r_live.returncode})")
    finally:
        stop_proc(xdp_p)
        stop_proc(gtk_p)
        stop_proc(sess_p)
        stop_proc(srv)

    print(f"Portal integration passed={passed} failed={failed}")
    sys.exit(0 if failed == 0 else 1)


if __name__ == "__main__":
    main()
