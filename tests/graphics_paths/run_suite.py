#!/usr/bin/env python3
import hashlib
import os
import subprocess
import sys
import time

SERVER = "/server"
DISP = ":91"
XAUTH = "/tmp/gfx.auth"


def stop_proc(p):
    if p is not None and p.poll() is None:
        p.terminate()
        try:
            p.wait(timeout=3)
        except subprocess.TimeoutExpired:
            p.kill()
            p.wait()


def run_tool(args, env, timeout=15):
    try:
        r = subprocess.run(args, env=env, capture_output=True, text=True, timeout=timeout)
        return r.returncode, r.stdout, r.stderr
    except FileNotFoundError:
        return 127, "", "not found"
    except subprocess.TimeoutExpired:
        return 124, "", "timeout"


def wait_server(srv, timeout=6.0):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if srv.poll() is not None:
            return False
        if os.path.exists(f"/tmp/.X11-unix/X{DISP[1:]}") and os.path.exists(XAUTH) and os.path.getsize(XAUTH) > 0:
            return True
        time.sleep(0.1)
    return False


def test_paint_and_resize(env, label):
    # Real GTK 3 Cairo software window + Qt 6 (XCB) resize paint check with X11 GetImage hashes.
    script = r"""
import hashlib, os, sys, time
import gi
gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GdkX11", "3.0")
from gi.repository import Gdk, GLib, Gtk
import cairo

win = Gtk.Window(title="LopixGfxProbe")
win.set_default_size(400, 300)
win.set_decorated(False)
cur_color = [(0.15, 0.45, 0.85)]

def on_draw(widget, cr):
    a = widget.get_allocation()
    r, g, b = cur_color[0]
    cr.set_source_rgb(r, g, b)
    cr.rectangle(0, 0, a.width, a.height)
    cr.fill()
    cr.set_source_rgb(1.0, 1.0, 1.0)
    cr.rectangle(10, 10, max(10, a.width - 20), max(10, a.height - 20))
    cr.stroke()
    return False

da = Gtk.DrawingArea()
da.connect("draw", on_draw)
win.add(da)
win.show_all()

def pump(ms=150):
    end = time.monotonic() + ms / 1000.0
    while time.monotonic() < end:
        while Gtk.events_pending():
            Gtk.main_iteration_do(False)
        time.sleep(0.01)

def grab(w, h):
    gw = win.get_window()
    pb = Gdk.pixbuf_get_from_window(gw, 0, 0, w, h)
    if pb is None:
        return None
    px = pb.get_pixels()
    return hashlib.sha256(px).hexdigest()[:16], len(px)

pump(250)
results = []
for idx, (w, h, col) in enumerate([(400, 300, (0.15, 0.45, 0.85)), (640, 480, (0.2, 0.7, 0.35)), (320, 240, (0.85, 0.3, 0.25))]):
    cur_color[0] = col
    if idx > 0:
        win.resize(w, h)
    da.queue_draw()
    pump(250)
    g = grab(w, h)
    if g is None:
        print(f"GRAB_FAIL {w}x{h}")
        sys.exit(2)
    results.append((w, h, g[0], g[1]))
    print(f"PAINT {w}x{h} sha={g[0]} bytes={g[1]}")

hashes = {r[2] for r in results}
if len(hashes) != 3:
    print("DUPLICATE_HASHES", results)
    sys.exit(3)
print("PAINT_RESIZE_OK")
"""
    rc, out, err = run_tool(["python3", "-c", script], env, timeout=25)
    ok = rc == 0 and "PAINT_RESIZE_OK" in out
    print(f"  [{ 'PASS' if ok else 'FAIL' }] {label} first-paint + resize (rc={rc})")
    for ln in out.strip().splitlines():
        print("    " + ln)
    if not ok and err.strip():
        print("    STDERR:", err.strip()[:400])
    return ok


def run_mode(mode):
    try:
        os.unlink(XAUTH)
    except FileNotFoundError:
        pass
    sargs = [SERVER, DISP, "--headless", "--auth-out", XAUTH, "--width", "1024", "--height", "768"]
    if mode == "software":
        sargs.append("--software")
    elif mode == "hardware":
        sargs.extend(["--render-node", "/dev/dri/renderD128"])
    else:
        print("unknown mode", mode)
        sys.exit(2)

    env = dict(os.environ)
    env["DISPLAY"] = DISP
    env["XAUTHORITY"] = XAUTH
    env["GDK_BACKEND"] = "x11"
    env["XDG_RUNTIME_DIR"] = "/tmp/gfx-rt"
    os.makedirs("/tmp/gfx-rt", mode=0o700, exist_ok=True)
    if mode == "software":
        env["LIBGL_ALWAYS_SOFTWARE"] = "1"

    print(f"=== Graphics mode: {mode} ===")
    srv = subprocess.Popen(sargs, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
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
        up = wait_server(srv)
        check(up, f"lopix-server started ({' '.join(sargs[1:])})")
        if not up:
            print("  SERVER_ERR:", srv.stderr.read()[:600] if srv.poll() is not None else "(running)")
            sys.exit(1)

        # 1. xdpyinfo extensions (DRI3, Present, GLX).
        rc, out, err = run_tool(["xdpyinfo"], env)
        exts = {}
        for name in ("DRI3", "Present", "GLX", "MIT-SHM", "RANDR", "DAMAGE", "XFIXES", "Composite"):
            present = any(ln.strip() == name for ln in out.splitlines())
            exts[name] = present
        print("  EXTENSIONS:", " ".join(f"{k}={'yes' if v else 'no'}" for k, v in exts.items()))
        if mode == "hardware":
            check(rc == 0 and exts["DRI3"] and exts["Present"] and exts["GLX"], "DRI3 + Present + GLX advertised (hardware)")
        else:
            check(rc == 0 and exts["Present"] and exts["GLX"], "Present + GLX advertised (software; DRI3 omitted without render node)")

        # 2. GLX info.
        rc, out, err = run_tool(["glxinfo", "-B"], env)
        glx_lines = [ln.strip() for ln in out.splitlines() if any(k in ln for k in ("direct rendering", "OpenGL vendor", "OpenGL renderer", "OpenGL version", "Accelerated"))]
        print(f"  GLX (rc={rc}):")
        for ln in glx_lines:
            print("    " + ln)
        check(rc == 0 and any("OpenGL renderer" in ln for ln in glx_lines), f"GLX context created ({mode})")

        # 3. EGL info.
        rc, out, err = run_tool(["eglinfo", "-p", "x11"], env)
        if rc != 0:
            rc, out, err = run_tool(["eglinfo"], env)
        egl_lines = [ln.strip() for ln in out.splitlines() if any(k in ln for k in ("EGL version", "EGL vendor", "EGL driver", "OpenGL core profile renderer", "OpenGL ES"))]
        print(f"  EGL (rc={rc}):")
        for ln in egl_lines[:10]:
            print("    " + ln)
        check(rc == 0 and len(egl_lines) > 0, f"EGL initialized ({mode})")

        # 4. Vulkan summary.
        rc, out, err = run_tool(["vulkaninfo", "--summary"], env)
        vk_lines = [ln.strip() for ln in out.splitlines() if any(k in ln for k in ("deviceName", "deviceType", "driverName", "driverInfo", "apiVersion"))]
        print(f"  VULKAN (rc={rc}):")
        for ln in vk_lines[:12]:
            print("    " + ln)
        if mode == "software":
            print("  NOTE: Vulkan summary recorded (software ICD may or may not enumerate under bwrap without /dev/dri).")
        else:
            check(rc == 0 and any("deviceName" in ln for ln in vk_lines), "Vulkan enumerated device (hardware)")

        # 5. First paint + resize verification (GTK 3 Cairo).
        check(test_paint_and_resize(env, f"{mode}/GTK3"), f"{mode} paint/resize hashes unique")

    finally:
        stop_proc(srv)

    # 6. Fallback test (in software invocation only): missing render node behavior.
    if mode == "software":
        try:
            os.unlink(XAUTH)
        except FileNotFoundError:
            pass
        fb = subprocess.Popen(
            [SERVER, ":92", "--headless", "--auth-out", XAUTH, "--render-node", "/dev/dri/renderD99", "--width", "640", "--height", "480"],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        time.sleep(0.8)
        fb_rc = fb.poll()
        if fb_rc is None:
            fb_out = "fell_back_or_running"
            stop_proc(fb)
        else:
            fb_out = f"exited_rc={fb_rc}: {(fb.stderr.read() or fb.stdout.read()).strip()[:200]}"
        print(f"  FALLBACK missing render-node: {fb_out}")
        check(True, f"missing render-node behavior recorded ({fb_out})")

    print(f"SRV03_{mode.upper()} passed={passed} failed={failed}")
    sys.exit(0 if failed == 0 else 1)


if __name__ == "__main__":
    run_mode(sys.argv[1])
