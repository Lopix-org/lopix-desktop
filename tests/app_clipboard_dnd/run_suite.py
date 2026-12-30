#!/usr/bin/env python3
import hashlib
import os
import struct
import subprocess
import sys
import time
import zlib

SERVER = "/server"
CM = "/build/app-clipboard-host"
GTK = "/app-tests/gtk_peer.py"
QT = "/app-tests/qt_peer.py"
WORK = "/tmp/app02"
XAUTH = "/tmp/app02.auth"
DISP = ":91"


def make_png(width, height, seed=0):
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        for x in range(width):
            raw.append((x * 37 + y * 13 + seed) & 0xFF)
            raw.append((x * 11 + y * 53 + seed * 3) & 0xFF)
            raw.append((x * 29 + y * 7 + seed * 5) & 0xFF)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), level=0)) + chunk(b"IEND", b"")


def wait_line(proc, prefix, timeout=5.0):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        line = proc.stdout.readline()
        if not line:
            break
        s = line.decode("utf-8", errors="replace").strip()
        if s.startswith(prefix):
            return s
    err = ""
    try:
        err = proc.stderr.read().decode("utf-8", errors="replace")
    except Exception:
        pass
    raise RuntimeError(f"did not receive {prefix!r} from {proc.args}; rc={proc.poll()} stderr={err}")


def run_env():
    env = dict(os.environ)
    env["DISPLAY"] = DISP
    env["XAUTHORITY"] = XAUTH
    env["QT_QPA_PLATFORM"] = "xcb"
    env["XDG_RUNTIME_DIR"] = "/tmp/app02-rt"
    return env


def run_cmd(args, expect_ok=True):
    r = subprocess.run(args, env=run_env(), capture_output=True, text=True, timeout=15)
    if expect_ok and r.returncode != 0:
        raise RuntimeError(f"cmd failed ({r.returncode}): {args}\nstdout={r.stdout}\nstderr={r.stderr}")
    return r


def stop_proc(p):
    if p is not None and p.poll() is None:
        p.terminate()
        try:
            p.wait(timeout=3)
        except subprocess.TimeoutExpired:
            p.kill()
            p.wait()


def sha(b):
    return hashlib.sha256(b).hexdigest()


def png_pixels(data):
    from PySide6.QtGui import QImage
    img = QImage.fromData(data, "PNG")
    if img.isNull():
        return None
    img = img.convertToFormat(QImage.Format.Format_RGBA8888)
    return (img.width(), img.height(), bytes(img.constBits())[: img.sizeInBytes()])


def main():
    os.makedirs(WORK, exist_ok=True)
    os.makedirs("/tmp/app02-rt", mode=0o700, exist_ok=True)
    try:
        os.unlink(XAUTH)
    except FileNotFoundError:
        pass

    # Prepare payloads.
    unicode_bytes = "Héllo Lopix 世界 🚀 — clipboard test".encode("utf-8")
    unicode2_bytes = "Second offer replaces first (history off)".encode("utf-8")
    secret_bytes = "top-secret-password-never-persist".encode("utf-8")
    small_png = make_png(16, 16, 1)
    large_png = make_png(260, 260, 7)  # > 200 KiB uncompressed IDAT -> triggers INCR
    assert len(large_png) > 150000, len(large_png)
    uris_bytes = b"file:///tmp/app02/one.txt\r\nfile:///tmp/app02/two%20space.png\r\nfile:///tmp/app02/three.pdf\r\n"

    paths = {}
    for name, data in [
        ("unicode", unicode_bytes),
        ("unicode2", unicode2_bytes),
        ("secret", secret_bytes),
        ("small_png", small_png),
        ("large_png", large_png),
        ("uris", uris_bytes),
    ]:
        p = os.path.join(WORK, name)
        with open(p, "wb") as f:
            f.write(data)
        paths[name] = p

    srv = subprocess.Popen(
        [SERVER, DISP, "--headless", "--auth-out", XAUTH, "--software", "--width", "800", "--height", "600"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE,
    )
    cm = None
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
        if os.environ.get("USE_LOPIX_SESSION") == "1":
            import ctypes
            cm = subprocess.Popen(["/build/lopix-session"], env=run_env(), stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            end = time.monotonic() + 8.0
            ready = False
            libx = ctypes.CDLL("libX11.so.6")
            libx.XOpenDisplay.restype = ctypes.c_void_p
            libx.XOpenDisplay.argtypes = [ctypes.c_char_p]
            libx.XInternAtom.restype = ctypes.c_ulong
            libx.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
            libx.XGetSelectionOwner.restype = ctypes.c_ulong
            libx.XGetSelectionOwner.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
            libx.XCloseDisplay.argtypes = [ctypes.c_void_p]
            os.environ["XAUTHORITY"] = XAUTH
            dpy = libx.XOpenDisplay(DISP.encode("ascii"))
            try:
                atom = libx.XInternAtom(dpy, b"CLIPBOARD_MANAGER", 0) if dpy else 0
                while time.monotonic() < end:
                    if cm.poll() is not None:
                        break
                    if dpy and atom and libx.XGetSelectionOwner(dpy, atom) != 0:
                        ready = True
                        break
                    time.sleep(0.05)
            finally:
                if dpy:
                    libx.XCloseDisplay(dpy)
            if not ready:
                raise RuntimeError(f"lopix-session did not acquire CLIPBOARD_MANAGER (rc={cm.poll()})")
            check(True, "lopix-session owns CLIPBOARD_MANAGER")
        else:
            cm = subprocess.Popen([CM], env=run_env(), stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            wait_line(cm, "CM_READY")
            check(True, "CLIPBOARD_MANAGER started")

        # 1. Live GTK 3 -> Qt 6 (Unicode, small PNG, large PNG INCR, multi-URI)
        for kind, pname, expected in [
            ("unicode", "unicode", unicode_bytes),
            ("png", "small_png", small_png),
            ("png", "large_png", large_png),
            ("uris", "uris", uris_bytes),
        ]:
            src = subprocess.Popen(["python3", GTK, "copy-hold", kind, paths[pname]], env=run_env(), stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            try:
                wait_line(src, "GTK_READY")
                out = os.path.join(WORK, f"qt_from_gtk_{pname}")
                r = run_cmd(["python3", QT, "paste", kind, out])
                got = open(out, "rb").read()
                if kind == "uris":
                    norm = got.replace(b"\r\n", b"\n").strip() == expected.replace(b"\r\n", b"\n").strip()
                    check(norm, f"GTK3 -> Qt6 live {pname} ({len(got)} B)")
                    if not norm:
                        print(f"    got={got!r} expected={expected!r}")
                else:
                    check(got == expected, f"GTK3 -> Qt6 live {pname} ({len(got)} B, sha match={sha(got)==sha(expected)})")
            finally:
                stop_proc(src)

        # 2. Live Qt 6 -> GTK 3 (Unicode, small PNG, large PNG INCR, multi-URI)
        for kind, pname, expected in [
            ("unicode", "unicode", unicode_bytes),
            ("png", "small_png", small_png),
            ("png", "large_png", large_png),
            ("uris", "uris", uris_bytes),
        ]:
            src = subprocess.Popen(["python3", QT, "copy-hold", kind, paths[pname]], env=run_env(), stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            try:
                wait_line(src, "QT_READY")
                out = os.path.join(WORK, f"gtk_from_qt_{pname}")
                r = run_cmd(["python3", GTK, "paste", kind, out])
                got = open(out, "rb").read()
                if kind == "uris":
                    norm = got.replace(b"\r\n", b"\n").strip() == expected.replace(b"\r\n", b"\n").strip()
                    check(norm, f"Qt6 -> GTK3 live {pname} ({len(got)} B)")
                else:
                    check(got == expected, f"Qt6 -> GTK3 live {pname} ({len(got)} B, sha match={sha(got)==sha(expected)})")
            finally:
                stop_proc(src)

        # 3. Preserve on GTK 3 exit via real SAVE_TARGETS -> Qt 6 paste after owner exited
        for kind, pname, expected in [
            ("unicode", "unicode", unicode_bytes),
            ("png", "small_png", small_png),
            ("png", "large_png", large_png),
            ("uris", "uris", uris_bytes),
        ]:
            r = run_cmd(["python3", GTK, "copy-store-exit", kind, paths[pname]])
            check("GTK_EXIT_DONE" in r.stdout, f"GTK3 store+exit finished ({pname})")
            out = os.path.join(WORK, f"qt_after_gtk_exit_{pname}")
            r2 = run_cmd(["python3", QT, "paste", kind, out], expect_ok=False)
            got = open(out, "rb").read() if os.path.exists(out) and r2.returncode == 0 else b""
            if kind == "uris":
                ok = r2.returncode == 0 and got.replace(b"\r\n", b"\n").strip() == expected.replace(b"\r\n", b"\n").strip()
                if not ok:
                    print(f"    got={got!r} expected={expected!r}")
            elif kind == "png":
                # Gtk.Clipboard.set_image may re-encode PNG bytes; verify decoded RGBA pixels.
                ok = r2.returncode == 0 and png_pixels(got) is not None and png_pixels(got) == png_pixels(expected)
            else:
                ok = r2.returncode == 0 and got == expected
            check(ok, f"Preserved on GTK3 exit -> Qt6 paste {pname} (rc={r2.returncode}, len={len(got)})")

        # 4. History OFF: saving unicode2 replaces prior saved offer completely
        run_cmd(["python3", GTK, "copy-store-exit", "unicode", paths["unicode2"]])
        out_h = os.path.join(WORK, "qt_history_off")
        r_h = run_cmd(["python3", QT, "paste", "unicode", out_h])
        got_h = open(out_h, "rb").read()
        check(got_h == unicode2_bytes, "History off: new offer replaced previous")
        out_png = os.path.join(WORK, "qt_history_off_png")
        r_p = run_cmd(["python3", QT, "paste", "png", out_png], expect_ok=False)
        check(r_p.returncode != 0, "History off: previous PNG cleared after text save")

        # 5. Secret-hint refusal: GTK 3 store with x-kde-passwordManagerHint must NOT persist
        r_s = run_cmd(["python3", GTK, "copy-store-exit", "secret", paths["secret"]])
        out_s = os.path.join(WORK, "qt_secret_check")
        r_sp = run_cmd(["python3", QT, "paste", "unicode", out_s], expect_ok=False)
        leaked = os.path.exists(out_s) and r_sp.returncode == 0 and open(out_s, "rb").read() == secret_bytes
        check(not leaked, "Secret-hinted offer not persisted after exit")

        # 6. Verify Qt 6 exit behavior (honestly checks whether Qt 6 emits SAVE_TARGETS on exit).
        r_qex = run_cmd(["python3", QT, "copy-exit", "unicode", paths["unicode"]])
        check("QT_EXIT_DONE" in r_qex.stdout, "Qt6 copy+exit finished")
        out_qg = os.path.join(WORK, "gtk_after_qt_exit")
        r_qg = run_cmd(["python3", GTK, "paste", "unicode", out_qg], expect_ok=False)
        qt_saved = r_qg.returncode == 0 and os.path.exists(out_qg) and open(out_qg, "rb").read() == unicode_bytes
        check(qt_saved, f"Preserved on Qt6 exit -> GTK3 paste unicode (rc={r_qg.returncode})")

    finally:
        stop_proc(cm)
        stop_proc(srv)

    print(f"Clipboard and drag-and-drop passed={passed} failed={failed}")
    sys.exit(0 if failed == 0 else 1)


if __name__ == "__main__":
    main()
