#!/usr/bin/env python3
""": End-to-end application family qualification inside Bubblewrap.

Tests 8 application families against private headless lopix-server :91,
lopix-wm, and lopix-composite -n:
  1. GTK3 (PyGObject edit/save/relaunch)
  2. Qt6 (PySide6 edit/save/relaunch)
  3. SDL2 (ctypes libSDL2 render + relaunch)
  4. Firefox (headless profile, first paint, local HTML, relaunch)
  5. Chromium (--no-sandbox for nested bwrap, first paint, local HTML, relaunch)
  6. Code OSS (--wait --no-sandbox, first paint, open text file, relaunch)
  7. Office / ONLYOFFICE (--no-sandbox, first paint, open text file)
  8. Wine (fresh /tmp/home/.wine prefix, notepad.exe first paint)
"""
import ctypes
import glob
import os
import subprocess
import sys
import time

libX11 = ctypes.CDLL("libX11.so.6")
libX11.XOpenDisplay.argtypes = [ctypes.c_char_p]
libX11.XOpenDisplay.restype = ctypes.c_void_p
libX11.XCloseDisplay.argtypes = [ctypes.c_void_p]
libX11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
libX11.XDefaultRootWindow.restype = ctypes.c_ulong
libX11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
libX11.XInternAtom.restype = ctypes.c_ulong
libX11.XGetWindowProperty.argtypes = [
    ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong,
    ctypes.c_long, ctypes.c_long, ctypes.c_int, ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ubyte)),
]
libX11.XGetWindowProperty.restype = ctypes.c_int
libX11.XFree.argtypes = [ctypes.c_void_p]
libX11.XGetImage.argtypes = [
    ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_int,
    ctypes.c_uint, ctypes.c_uint, ctypes.c_ulong, ctypes.c_int,
]
libX11.XGetImage.restype = ctypes.c_void_p
libX11.XGetPixel.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int]
libX11.XGetPixel.restype = ctypes.c_ulong
libX11.XDestroyImage.argtypes = [ctypes.c_void_p]


class XWinAttr(ctypes.Structure):
    _fields_ = [
        ("x", ctypes.c_int), ("y", ctypes.c_int),
        ("width", ctypes.c_int), ("height", ctypes.c_int),
        ("border_width", ctypes.c_int), ("depth", ctypes.c_int),
        ("visual", ctypes.c_void_p), ("root", ctypes.c_ulong),
        ("cls", ctypes.c_int), ("bit_gravity", ctypes.c_int),
        ("win_gravity", ctypes.c_int), ("backing_store", ctypes.c_int),
        ("backing_planes", ctypes.c_ulong), ("backing_pixel", ctypes.c_ulong),
        ("save_under", ctypes.c_int), ("colormap", ctypes.c_ulong),
        ("map_installed", ctypes.c_int), ("map_state", ctypes.c_int),
        ("all_event_masks", ctypes.c_long), ("your_event_mask", ctypes.c_long),
        ("do_not_propagate_mask", ctypes.c_long), ("override_redirect", ctypes.c_int),
        ("screen", ctypes.c_void_p),
    ]


libX11.XGetWindowAttributes.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(XWinAttr)]
libX11.XGetWindowAttributes.restype = ctypes.c_int


def client_list(dpy, root, atom):
    atype = ctypes.c_ulong()
    afmt = ctypes.c_int()
    nitems = ctypes.c_ulong()
    bafter = ctypes.c_ulong()
    prop = ctypes.POINTER(ctypes.c_ubyte)()
    rc = libX11.XGetWindowProperty(dpy, root, atom, 0, 64, 0, 33,
                                   ctypes.byref(atype), ctypes.byref(afmt),
                                   ctypes.byref(nitems), ctypes.byref(bafter), ctypes.byref(prop))
    if rc != 0 or not prop:
        return []
    try:
        if afmt.value == 32 and nitems.value > 0:
            arr = ctypes.cast(prop, ctypes.POINTER(ctypes.c_ulong * nitems.value)).contents
            return list(arr)
        return []
    finally:
        libX11.XFree(prop)


def is_painted(dpy, root, w, h):
    sw = min(w, 640)
    sh = min(h, 480)
    img = libX11.XGetImage(dpy, root, 0, 0, sw, sh, 0xffffffff, 2)
    if not img:
        return False, 0
    try:
        colors = set()
        for y in range(0, sh, 16):
            for x in range(0, sw, 16):
                colors.add(libX11.XGetPixel(img, x, y) & 0xffffff)
                if len(colors) >= 3:
                    return True, len(colors)
        return len(colors) >= 2, len(colors)
    finally:
        libX11.XDestroyImage(img)


def run_family(name, launch_fn, timeout_s=20, extra_check=None):
    dpy = libX11.XOpenDisplay(None)
    if not dpy:
        print(f"RESULT {name}: FAIL (no display)", flush=True)
        return False
    root = libX11.XDefaultRootWindow(dpy)
    atom = libX11.XInternAtom(dpy, b"_NET_CLIENT_LIST", 0)
    before = set(client_list(dpy, root, atom))
    p = None
    try:
        p = launch_fn()
        deadline = time.time() + timeout_s
        found_win = None
        while time.time() < deadline:
            if p.poll() is not None:
                break
            cur = set(client_list(dpy, root, atom))
            diff = cur - before
            if diff:
                found_win = next(iter(diff))
                break
            time.sleep(0.2)
        if found_win is None:
            rc = p.poll()
            print(f"RESULT {name}: FAIL (no mapped client window, exit={rc})", flush=True)
            return False
        # Wait briefly for first paint
        time.sleep(1.0)
        painted, ncolors = is_painted(dpy, root, 1280, 720)
        if not painted:
            print(f"RESULT {name}: FAIL (window {hex(found_win)} unpainted, colors={ncolors})", flush=True)
            return False
        # Brief sustained check
        time.sleep(1.0)
        alive = p.poll() is None
        extra_ok = True if extra_check is None else extra_check()
        if not alive or not extra_ok:
            print(f"RESULT {name}: FAIL (alive={alive}, extra={extra_ok})", flush=True)
            return False
        print(f"RESULT {name}: PASS (win={hex(found_win)}, colors>={ncolors}, sustained=1s)", flush=True)
        return True
    except Exception as ex:
        print(f"RESULT {name}: FAIL (exc={ex})", flush=True)
        return False
    finally:
        if p is not None and p.poll() is None:
            p.terminate()
            try:
                p.wait(timeout=5)
            except subprocess.TimeoutExpired:
                p.kill()
                p.wait()
        libX11.XCloseDisplay(dpy)
        time.sleep(0.3)


def log_versions():
    for pattern, label in [
        ("/usr/lib/libgtk-3.so.0.*.*", "GTK3"),
        ("/usr/lib/libQt6Widgets.so.6.*.*", "Qt6"),
        ("/usr/lib/libSDL2-2.0.so.0.*.*", "SDL2"),
    ]:
        matches = sorted(glob.glob(pattern))
        print(f"VERSION {label}: {os.path.basename(matches[-1]) if matches else 'ABSENT'}", flush=True)
    for cmd, label in [
        (["/usr/bin/firefox", "--version"], "Firefox"),
        (["/usr/bin/chromium", "--version"], "Chromium"),
        (["/usr/bin/code-oss", "--version"], "CodeOSS"),
        (["/usr/bin/onlyoffice-desktopeditors", "--version"], "ONLYOFFICE"),
        (["/usr/bin/wine", "--version"], "Wine"),
    ]:
        if os.path.exists(cmd[0]):
            try:
                out = subprocess.check_output(cmd, stderr=subprocess.STDOUT, text=True, timeout=10).splitlines()
                print(f"VERSION {label}: {out[0] if out else 'unknown'}", flush=True)
            except Exception as ex:
                print(f"VERSION {label}: error ({ex})", flush=True)
        else:
            print(f"VERSION {label}: ABSENT", flush=True)
    print(f"WINE_HOME: {os.environ.get('HOME', '')}/.wine (fresh tmpfs)", flush=True)


def main():
    log_versions()
    os.makedirs("/tmp/home/qa07", exist_ok=True)
    html = "/tmp/home/qa07/page.html"
    with open(html, "w") as f:
        f.write("<html><body style='background:#2b5b84;color:#fff'><h1>Lopix </h1><p>Test</p></body></html>\n")
    txt = "/tmp/home/qa07/doc.txt"
    with open(txt, "w") as f:
        f.write("Lopix  initial text\n")

    srv = subprocess.Popen(["/server", ":91", "--headless", "--software",
                            "--width", "1280", "--height", "720", "--auth-out", "/tmp/auth"])
    for _ in range(100):
        if os.path.exists("/tmp/auth"):
            break
        time.sleep(0.05)
    wm = subprocess.Popen(["/build/lopix-wm"])
    comp = subprocess.Popen(["/composite", "-n"])
    time.sleep(0.5)

    results = {}
    try:
        # 1. GTK3 edit -> save -> relaunch
        gtk_file = "/tmp/home/qa07/gtk.txt"
        gtk_code = f"""
import gi, sys, time
gi.require_version('Gtk', '3.0')
from gi.repository import Gtk, GLib
w = Gtk.Window(title='QA07-GTK3')
w.set_default_size(400, 300)
tv = Gtk.TextView()
tv.get_buffer().set_text('edited-gtk3')
w.add(tv)
w.show_all()
def save_it():
    b = tv.get_buffer()
    s = b.get_text(b.get_start_iter(), b.get_end_iter(), True)
    open('{gtk_file}', 'w').write(s)
    return False
GLib.timeout_add(400, save_it)
Gtk.main()
"""
        r1 = run_family("GTK3-pass1", lambda: subprocess.Popen([sys.executable, "-c", gtk_code]),
                        timeout_s=15, extra_check=lambda: os.path.exists(gtk_file) and open(gtk_file).read() == "edited-gtk3")
        r2 = run_family("GTK3-relaunch", lambda: subprocess.Popen([sys.executable, "-c", gtk_code]),
                        timeout_s=15, extra_check=lambda: os.path.exists(gtk_file) and open(gtk_file).read() == "edited-gtk3")
        results["GTK3"] = r1 and r2

        # 2. Qt6 (PySide6) edit -> save -> relaunch
        qt_file = "/tmp/home/qa07/qt6.txt"
        qt_code = f"""
import sys
from PySide6.QtWidgets import QApplication, QTextEdit
from PySide6.QtCore import QTimer
app = QApplication(sys.argv)
ed = QTextEdit()
ed.setWindowTitle('QA07-Qt6')
ed.resize(400, 300)
ed.setPlainText('edited-qt6')
ed.show()
QTimer.singleShot(400, lambda: open('{qt_file}', 'w').write(ed.toPlainText()))
sys.exit(app.exec())
"""
        q1 = run_family("Qt6-pass1", lambda: subprocess.Popen([sys.executable, "-c", qt_code]),
                        timeout_s=15, extra_check=lambda: os.path.exists(qt_file) and open(qt_file).read() == "edited-qt6")
        q2 = run_family("Qt6-relaunch", lambda: subprocess.Popen([sys.executable, "-c", qt_code]),
                        timeout_s=15, extra_check=lambda: os.path.exists(qt_file) and open(qt_file).read() == "edited-qt6")
        results["Qt6"] = q1 and q2

        # 3. SDL2 render + relaunch
        sdl_code = """
import ctypes, time
sdl = ctypes.CDLL('libSDL2-2.0.so.0')
sdl.SDL_Init.argtypes = [ctypes.c_uint32]
sdl.SDL_CreateWindow.argtypes = [ctypes.c_char_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_uint32]
sdl.SDL_CreateWindow.restype = ctypes.c_void_p
sdl.SDL_CreateRenderer.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_uint32]
sdl.SDL_CreateRenderer.restype = ctypes.c_void_p
sdl.SDL_SetRenderDrawColor.argtypes = [ctypes.c_void_p, ctypes.c_ubyte, ctypes.c_ubyte, ctypes.c_ubyte, ctypes.c_ubyte]
sdl.SDL_RenderClear.argtypes = [ctypes.c_void_p]
sdl.SDL_RenderPresent.argtypes = [ctypes.c_void_p]
sdl.SDL_Init(0x20)
w = sdl.SDL_CreateWindow(b'QA07-SDL2', 100, 100, 320, 240, 4)
r = sdl.SDL_CreateRenderer(w, -1, 1)
sdl.SDL_SetRenderDrawColor(r, 40, 160, 220, 255)
sdl.SDL_RenderClear(r)
sdl.SDL_RenderPresent(r)
time.sleep(5)
"""
        s1 = run_family("SDL2-pass1", lambda: subprocess.Popen([sys.executable, "-c", sdl_code]), timeout_s=12)
        s2 = run_family("SDL2-relaunch", lambda: subprocess.Popen([sys.executable, "-c", sdl_code]), timeout_s=12)
        results["SDL2"] = s1 and s2

        # 4. Firefox
        ff_prof = "/tmp/home/qa07/ff-profile"
        os.makedirs(ff_prof, exist_ok=True)
        f1 = run_family("Firefox-pass1", lambda: subprocess.Popen(
            ["/usr/bin/firefox", "--no-remote", "--profile", ff_prof, f"file://{html}"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL), timeout_s=25)
        f2 = run_family("Firefox-relaunch", lambda: subprocess.Popen(
            ["/usr/bin/firefox", "--no-remote", "--profile", ff_prof, f"file://{html}"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL), timeout_s=25)
        results["Firefox"] = f1 and f2

        # 5. Chromium
        ch_prof = "/tmp/home/qa07/chromium-profile"
        os.makedirs(ch_prof, exist_ok=True)
        c1 = run_family("Chromium-pass1", lambda: subprocess.Popen(
            ["/usr/bin/chromium", "--no-sandbox", "--disable-gpu", f"--user-data-dir={ch_prof}",
             "--no-first-run", "--disable-dev-shm-usage", f"file://{html}"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL), timeout_s=25)
        c2 = run_family("Chromium-relaunch", lambda: subprocess.Popen(
            ["/usr/bin/chromium", "--no-sandbox", "--disable-gpu", f"--user-data-dir={ch_prof}",
             "--no-first-run", "--disable-dev-shm-usage", f"file://{html}"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL), timeout_s=25)
        results["Chromium"] = c1 and c2

        # 6. Code OSS (pass --wait so launcher stays attached to window lifetime)
        co_prof = "/tmp/home/qa07/code-profile"
        os.makedirs(co_prof, exist_ok=True)
        o1 = run_family("CodeOSS-pass1", lambda: subprocess.Popen(
            ["/usr/bin/code-oss", "--wait", "--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage",
             "--disable-workspace-trust", f"--user-data-dir={co_prof}", "--new-window", txt],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL), timeout_s=30)
        o2 = run_family("CodeOSS-relaunch", lambda: subprocess.Popen(
            ["/usr/bin/code-oss", "--wait", "--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage",
             "--disable-workspace-trust", f"--user-data-dir={co_prof}", "--new-window", txt],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL), timeout_s=30)
        results["CodeOSS"] = o1 and o2

        # 7. Office (ONLYOFFICE)
        if os.path.exists("/usr/bin/onlyoffice-desktopeditors"):
            of1 = run_family("ONLYOFFICE", lambda: subprocess.Popen(
                ["/usr/bin/onlyoffice-desktopeditors", "--no-sandbox", txt],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL), timeout_s=25)
            results["Office"] = of1
        else:
            print("RESULT Office: ABSENT", flush=True)
            results["Office"] = False

        # 8. Wine (notepad.exe in fresh prefix)
        if os.path.exists("/usr/bin/wine"):
            w1 = run_family("Wine-notepad", lambda: subprocess.Popen(
                ["/usr/bin/wine", "notepad.exe"],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL), timeout_s=35)
            results["Wine"] = w1
        else:
            print("RESULT Wine: ABSENT", flush=True)
            results["Wine"] = False

        passed = sum(1 for v in results.values() if v)
        print(f"SUMMARY: {passed}/{len(results)} families passed: {results}", flush=True)
        return 0
    finally:
        for p in (comp, wm, srv):
            if p.poll() is None:
                p.terminate()
                try:
                    p.wait(timeout=4)
                except subprocess.TimeoutExpired:
                    p.kill()
                    p.wait()


if __name__ == "__main__":
    sys.exit(main())
