#!/usr/bin/env python3
"""End-to-end application family qualification inside Bubblewrap.

run_suite.py FAMILY tests one of 8 application families against its own
headless lopix-server :91, lopix-wm, and lopix-composite -n. It fails when the
family fails; an application that is not installed is only named.
  gtk: GTK3 (PyGObject edit/save/relaunch)
  qt: Qt6 (PySide6 edit/save/relaunch)
  sdl: SDL2 (ctypes libSDL2 render + relaunch)
  firefox: Firefox (headless profile, first paint, local HTML, relaunch)
  chromium: Chromium (--no-sandbox for nested bwrap, first paint, local HTML, relaunch)
  code: Code OSS (--wait --no-sandbox, first paint, open text file, relaunch)
  office: Office / ONLYOFFICE (--no-sandbox, first paint, open text file)
  wine: Wine (fresh /tmp/home/.wine prefix, notepad.exe first paint)
"""
import ctypes
import glob
import os
import signal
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
libX11.XTranslateCoordinates.argtypes = [
    ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int, ctypes.c_int,
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_ulong),
]
libX11.XGetSelectionOwner.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
libX11.XGetSelectionOwner.restype = ctypes.c_ulong
# A window can go while it is looked at. Xlib would end the test for that.
ignore_error = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)(lambda d, e: 0)
libX11.XSetErrorHandler(ignore_error)


def client_list(dpy, root, atom):
    return read_longs(dpy, root, atom, 33)


def read_longs(dpy, window, atom, kind):
    atype = ctypes.c_ulong()
    afmt = ctypes.c_int()
    nitems = ctypes.c_ulong()
    bafter = ctypes.c_ulong()
    prop = ctypes.POINTER(ctypes.c_ubyte)()
    rc = libX11.XGetWindowProperty(dpy, window, atom, 0, 64, 0, kind,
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


def is_painted(dpy, root, win, color):
    """The window itself shows something: its own color, or three of them."""
    a = XWinAttr()
    child = ctypes.c_ulong()
    x, y = ctypes.c_int(), ctypes.c_int()
    if not libX11.XGetWindowAttributes(dpy, win, ctypes.byref(a)) or a.map_state != 2:
        return False, 0
    libX11.XTranslateCoordinates(dpy, win, root, 0, 0, ctypes.byref(x), ctypes.byref(y), ctypes.byref(child))
    left, top = max(x.value, 0), max(y.value, 0)
    w = min(x.value + a.width, 1280) - left
    h = min(y.value + a.height, 720) - top
    if w <= 0 or h <= 0:
        return False, 0
    img = libX11.XGetImage(dpy, root, left, top, w, h, 0xffffffff, 2)
    if not img:
        return False, 0
    try:
        if color is not None:
            return libX11.XGetPixel(img, w // 2, h // 2) & 0xffffff == color, 1
        colors = set()
        for py in range(0, h, 4):
            for px in range(0, w, 4):
                colors.add(libX11.XGetPixel(img, px, py) & 0xffffff)
                if len(colors) >= 3:
                    return True, len(colors)
        return False, len(colors)
    finally:
        libX11.XDestroyImage(img)


def saved_before(path):
    """The next start has to save it itself."""
    if os.path.exists(path):
        os.remove(path)


def wait_for(check, seconds):
    """Look until it is true. The last answer comes back."""
    deadline = time.time() + seconds
    while True:
        value = check()
        if value or time.time() >= deadline:
            return value
        time.sleep(0.05)


def run_family(name, launch_fn, timeout_s=20, extra_check=None, color=None):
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
        new = lambda: set(client_list(dpy, root, atom)) - before
        wait_for(lambda: new() or p.poll() is not None, timeout_s)
        if not new():
            print(f"RESULT {name}: FAIL (no mapped client window, exit={p.poll()})", flush=True)
            return False
        # An application may show a small window before its real one.
        found = lambda: [w for w in new() if is_painted(dpy, root, w, color)[0]]
        if not wait_for(found, timeout_s):
            print(f"RESULT {name}: FAIL (unpainted, windows={[hex(w) for w in new()]})", flush=True)
            return False
        # It stays for a second.
        time.sleep(1.0)
        alive = p.poll() is None and bool(found())
        extra_ok = True if extra_check is None else wait_for(extra_check, 5)
        if not alive or not extra_ok:
            print(f"RESULT {name}: FAIL (alive={alive}, extra={extra_ok})", flush=True)
            return False
        print(f"RESULT {name}: PASS (win={hex(found()[0])}, painted, sustained=1s)", flush=True)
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
                print(f"NOTE {name}: had to be killed", flush=True)
                p.kill()
                p.wait()
        # Code OSS lives on without its launcher. The next start would only be
        # another window of the same program.
        for w in set(client_list(dpy, root, atom)) - before:
            for pid in read_longs(dpy, w, libX11.XInternAtom(dpy, b"_NET_WM_PID", 0), 6):
                try:
                    os.kill(pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
        if not wait_for(lambda: set(client_list(dpy, root, atom)) <= before, 5):
            print(f"NOTE {name}: its window stayed", flush=True)
        libX11.XCloseDisplay(dpy)


LIBRARIES = {"gtk": ("GTK3", "/usr/lib/libgtk-3.so.0.*.*"), "qt": ("Qt6", "/usr/lib/libQt6Widgets.so.6.*.*"),
             "sdl": ("SDL2", "/usr/lib/libSDL2-2.0.so.0.*.*")}
PROGRAMS = {"firefox": "/usr/bin/firefox", "chromium": "/usr/bin/chromium", "code": "/usr/bin/code-oss",
            "office": "/usr/bin/onlyoffice-desktopeditors", "wine": "/usr/bin/wine"}


def log_version(family):
    """The makefile names the versions of the programs."""
    if family in LIBRARIES:
        label, pattern = LIBRARIES[family]
        matches = sorted(glob.glob(pattern))
        print(f"VERSION {label}: {os.path.basename(matches[-1]) if matches else 'ABSENT'}", flush=True)


def main():
    family = sys.argv[1]
    if family in PROGRAMS and not os.path.exists(PROGRAMS[family]):
        print(f"RESULT {family}: ABSENT, not tested", flush=True)
        return 0
    os.makedirs("/tmp/home/qa07", exist_ok=True)
    html = "/tmp/home/qa07/page.html"
    with open(html, "w") as f:
        f.write("<html><body style='background:#2b5b84;color:#fff'><h1>Lopix application test</h1><p>Test</p></body></html>\n")
    txt = "/tmp/home/qa07/doc.txt"
    with open(txt, "w") as f:
        f.write("Lopix application test initial text\n")

    srv = subprocess.Popen(["/server", ":91", "--headless", "--software",
                            "--width", "1280", "--height", "720", "--auth-out", "/tmp/auth"])
    for _ in range(100):
        if os.path.exists("/tmp/auth"):
            break
        time.sleep(0.05)
    wm = subprocess.Popen(["/build/lopix-wm"])
    comp = subprocess.Popen(["/composite", "-n"])
    log_version(family)
    probe = libX11.XOpenDisplay(None)
    ready = libX11.XInternAtom(probe, b"_NET_WM_CM_S0", 0)
    manager = libX11.XInternAtom(probe, b"WM_S0", 0)
    if not wait_for(lambda: libX11.XGetSelectionOwner(probe, ready) and libX11.XGetSelectionOwner(probe, manager), 10):
        print("RESULT desktop: FAIL (no window manager or compositor)", flush=True)
        return 1
    libX11.XCloseDisplay(probe)

    results = {}
    try:
        # 1. GTK3 edit -> save -> relaunch
        if family == "gtk":
            gtk_file = "/tmp/home/qa07/gtk.txt"
            gtk_code = f"""
import gi, sys, time
gi.require_version('Gtk', '3.0')
from gi.repository import Gtk, GLib
w = Gtk.Window(title='Lopix-GTK3')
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
            saved_before(gtk_file)
            r2 = run_family("GTK3-relaunch", lambda: subprocess.Popen([sys.executable, "-c", gtk_code]),
                            timeout_s=15, extra_check=lambda: os.path.exists(gtk_file) and open(gtk_file).read() == "edited-gtk3")
            results["GTK3"] = r1 and r2

        # 2. Qt6 (PySide6) edit -> save -> relaunch
        if family == "qt":
            qt_file = "/tmp/home/qa07/qt6.txt"
            qt_code = f"""
import sys
from PySide6.QtWidgets import QApplication, QTextEdit
from PySide6.QtCore import QTimer
app = QApplication(sys.argv)
ed = QTextEdit()
ed.setWindowTitle('Lopix-Qt6')
ed.resize(400, 300)
ed.setPlainText('edited-qt6')
ed.show()
QTimer.singleShot(400, lambda: open('{qt_file}', 'w').write(ed.toPlainText()))
sys.exit(app.exec())
"""
            q1 = run_family("Qt6-pass1", lambda: subprocess.Popen([sys.executable, "-c", qt_code]),
                            timeout_s=15, extra_check=lambda: os.path.exists(qt_file) and open(qt_file).read() == "edited-qt6")
            saved_before(qt_file)
            q2 = run_family("Qt6-relaunch", lambda: subprocess.Popen([sys.executable, "-c", qt_code]),
                            timeout_s=15, extra_check=lambda: os.path.exists(qt_file) and open(qt_file).read() == "edited-qt6")
            results["Qt6"] = q1 and q2

        # 3. SDL2 render + relaunch
        if family == "sdl":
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
w = sdl.SDL_CreateWindow(b'Lopix-SDL2', 100, 100, 320, 240, 4)
r = sdl.SDL_CreateRenderer(w, -1, 1)
sdl.SDL_SetRenderDrawColor(r, 40, 160, 220, 255)
sdl.SDL_RenderClear(r)
sdl.SDL_RenderPresent(r)
e = (ctypes.c_uint32 * 32)()
sdl.SDL_WaitEvent.argtypes = [ctypes.c_void_p]
while sdl.SDL_WaitEvent(e) and e[0] != 0x100: pass
"""
            s1 = run_family("SDL2-pass1", lambda: subprocess.Popen([sys.executable, "-c", sdl_code]), timeout_s=12, color=0x28A0DC)
            s2 = run_family("SDL2-relaunch", lambda: subprocess.Popen([sys.executable, "-c", sdl_code]), timeout_s=12, color=0x28A0DC)
            results["SDL2"] = s1 and s2

        # 4. Firefox
        if family == "firefox":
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
        if family == "chromium":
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
        if family == "code":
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
        if family == "office":
            results["Office"] = run_family("ONLYOFFICE", lambda: subprocess.Popen(
                ["/usr/bin/onlyoffice-desktopeditors", "--no-sandbox", txt],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL), timeout_s=25)

        # 8. Wine (notepad.exe in fresh prefix)
        if family == "wine":
            results["Wine"] = run_family("Wine-notepad", lambda: subprocess.Popen(
                ["/usr/bin/wine", "notepad.exe"],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL), timeout_s=35)

        return 0 if results and all(results.values()) else 1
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
