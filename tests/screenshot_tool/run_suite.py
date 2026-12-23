#!/usr/bin/env python3
import os
import struct
import subprocess
import sys
import time

SERVER = "/server"
COMPOSITE = "/composite"
SHOT = "/build/lopix-screenshot"
DISP = ":91"
XAUTH = "/tmp/shot.auth"
OUT_DIR = "/tmp/shot-out"


def stop_proc(p):
    if p is not None and p.poll() is None:
        p.terminate()
        try:
            p.wait(timeout=3)
        except subprocess.TimeoutExpired:
            p.kill()
            p.wait()


def png_dims(path):
    raw = open(path, "rb").read()
    assert raw[:8] == b"\x89PNG\r\n\x1a\n", "bad PNG signature"
    w, h = struct.unpack(">II", raw[16:24])
    return w, h, len(raw)


def main():
    mode = sys.argv[1]
    os.makedirs(OUT_DIR, exist_ok=True)
    for f in os.listdir(OUT_DIR):
        os.unlink(os.path.join(OUT_DIR, f))
    try:
        os.unlink(XAUTH)
    except FileNotFoundError:
        pass

    env = dict(os.environ)
    env["DISPLAY"] = DISP
    env["XAUTHORITY"] = XAUTH
    env["GDK_BACKEND"] = "x11"

    srv = subprocess.Popen(
        [SERVER, DISP, "--headless", "--auth-out", XAUTH, "--software", "--width", "800", "--height", "600"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE,
    )
    comp = None
    win_p = None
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

    try:
        for _ in range(40):
            if os.path.exists(f"/tmp/.X11-unix/X{DISP[1:]}") and os.path.exists(XAUTH) and os.path.getsize(XAUTH) > 0:
                break
            time.sleep(0.1)

        if mode == "composite":
            comp = subprocess.Popen([COMPOSITE], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            time.sleep(0.3)
            check(comp.poll() is None, "lopix-composite running")

        # Map a real GTK 3 colored window and grab its XID.
        win_script = r"""
import signal, sys, time
import gi
gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GdkX11", "3.0")
from gi.repository import Gtk
win = Gtk.Window(title="ShotTarget")
win.set_default_size(240, 160)
win.set_decorated(False)
win.move(100, 80)
da = Gtk.DrawingArea()
def on_draw(_w, cr):
    cr.set_source_rgb(0.1, 0.75, 0.35)
    cr.paint()
    return False
da.connect("draw", on_draw)
win.add(da)
win.show_all()
win.move(100, 80)
for _ in range(20):
    while Gtk.events_pending():
        Gtk.main_iteration_do(False)
    time.sleep(0.01)
print(f"XID={win.get_window().get_xid()}", flush=True)
signal.signal(signal.SIGTERM, lambda *_: Gtk.main_quit())
Gtk.main()
"""
        win_p = subprocess.Popen(["python3", "-c", win_script], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        xid_line = win_p.stdout.readline().strip()
        check(xid_line.startswith("XID="), f"target window mapped ({xid_line})")
        xid = xid_line.split("=")[1]
        comp_flag = ["--composited"] if mode == "composite" else []

        # 1. Full display capture.
        p_full = os.path.join(OUT_DIR, "full.png")
        r = subprocess.run([SHOT, "--full", "--out-dir", OUT_DIR, "--filename", "full.png"] + comp_flag, env=env, capture_output=True, text=True, timeout=15)
        ok_full = r.returncode == 0 and os.path.exists(p_full) and png_dims(p_full)[:2] == (800, 600)
        check(ok_full, f"full display PNG 800x600 ({mode}, rc={r.returncode})")
        if not ok_full:
            print("    OUT:", r.stdout, r.stderr)

        # 2. Region reverse-drag capture (normalized 200,150 -> 50,40 => 150x110).
        p_reg = os.path.join(OUT_DIR, "region.png")
        r = subprocess.run([SHOT, "--region", "200,150,50,40", "--out-dir", OUT_DIR, "--filename", "region.png"] + comp_flag, env=env, capture_output=True, text=True, timeout=15)
        ok_reg = r.returncode == 0 and os.path.exists(p_reg) and png_dims(p_reg)[:2] == (150, 110)
        check(ok_reg, f"reverse-drag region PNG 150x110 ({mode}, rc={r.returncode})")

        # 3. Window capture.
        p_win = os.path.join(OUT_DIR, "window.png")
        r = subprocess.run([SHOT, "--window", xid, "--out-dir", OUT_DIR, "--filename", "window.png"] + comp_flag, env=env, capture_output=True, text=True, timeout=15)
        ok_win = r.returncode == 0 and os.path.exists(p_win) and png_dims(p_win)[:2] == (240, 160)
        check(ok_win, f"window PNG 240x160 ({mode}, rc={r.returncode})")

        # 4. Traversal filename rejected, zero file written.
        r = subprocess.run([SHOT, "--full", "--out-dir", OUT_DIR, "--filename", "../evil.png"] + comp_flag, env=env, capture_output=True, text=True, timeout=15)
        check(r.returncode == 2 and not os.path.exists("/tmp/evil.png"), f"path traversal rejected ({mode})")

        # 5. Cancel writes nothing.
        r = subprocess.run([SHOT, "--full", "--out-dir", OUT_DIR, "--filename", "cancel.png", "--cancel"] + comp_flag, env=env, capture_output=True, text=True, timeout=15)
        check(r.returncode == 0 and "CANCELLED" in r.stdout and not os.path.exists(os.path.join(OUT_DIR, "cancel.png")), f"cancel writes zero files ({mode})")

    finally:
        stop_proc(win_p)
        stop_proc(comp)
        stop_proc(srv)

    print(f"APP04_{mode.upper()} passed={passed} failed={failed}")
    sys.exit(0 if failed == 0 else 1)


if __name__ == "__main__":
    main()
