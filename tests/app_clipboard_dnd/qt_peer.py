#!/usr/bin/env python3
import hashlib
import os
import signal
import sys

os.environ.setdefault("QT_QPA_PLATFORM", "xcb")
from PySide6.QtCore import QByteArray, QMimeData, QTimer, QUrl
from PySide6.QtGui import QGuiApplication
from PySide6.QtWidgets import QApplication


def run_copy(kind, payload_path, hold):
    app = QApplication(sys.argv[:1])
    data = open(payload_path, "rb").read()
    mime = QMimeData()
    if kind == "unicode":
        mime.setText(data.decode("utf-8"))
    elif kind == "png":
        mime.setData("image/png", QByteArray(data))
    elif kind == "uris":
        lines = [ln.strip() for ln in data.decode("utf-8").splitlines() if ln.strip()]
        mime.setUrls([QUrl(u) for u in lines])
    else:
        sys.exit(2)
    cb = QGuiApplication.clipboard()
    cb.setMimeData(mime)
    app.processEvents()
    if hold:
        signal.signal(signal.SIGTERM, lambda *_: app.quit())
        t = QTimer()
        t.timeout.connect(lambda: None)
        t.start(50)
        print("QT_READY", flush=True)
        app.exec()
        return
    QTimer.singleShot(400, app.quit)
    app.exec()
    print("QT_EXIT_DONE", flush=True)


def run_paste(kind, out_path):
    app = QApplication(sys.argv[:1])
    cb = QGuiApplication.clipboard()
    # Pump X11 events briefly so clipboard data is fetched cleanly.
    for _ in range(10):
        app.processEvents()
    mime = cb.mimeData()
    if kind == "unicode":
        raw = mime.text().encode("utf-8") if mime.hasText() else b""
    elif kind == "png":
        raw = bytes(mime.data("image/png")) if mime.hasFormat("image/png") else b""
    elif kind == "uris":
        if mime.hasUrls():
            raw = ("\r\n".join(u.toString(QUrl.ComponentFormattingOption.FullyEncoded) for u in mime.urls()) + "\r\n").encode("utf-8")
        else:
            raw = bytes(mime.data("text/uri-list")) if mime.hasFormat("text/uri-list") else b""
    else:
        sys.exit(2)
    if not raw:
        print("QT_EMPTY", flush=True)
        sys.exit(3)
    with open(out_path, "wb") as f:
        f.write(raw)
    print(f"QT_GOT len={len(raw)} sha256={hashlib.sha256(raw).hexdigest()}", flush=True)


def main():
    cmd = sys.argv[1]
    if cmd == "copy-hold":
        run_copy(sys.argv[2], sys.argv[3], True)
    elif cmd == "copy-exit":
        run_copy(sys.argv[2], sys.argv[3], False)
    elif cmd == "paste":
        run_paste(sys.argv[2], sys.argv[3])
    else:
        sys.exit(2)


if __name__ == "__main__":
    main()
