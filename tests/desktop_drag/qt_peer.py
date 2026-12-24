#!/usr/bin/env python3
"""The same as gtk_peer.py with Qt."""
import os
import shutil
import sys

os.environ["QT_QPA_PLATFORM"] = "xcb"
os.environ["QT_SCALE_FACTOR"] = "1"
from PySide6.QtCore import QMimeData, Qt, QUrl
from PySide6.QtGui import QDrag
from PySide6.QtWidgets import QApplication, QLabel

X, Y, FOLDER, LOG = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3], sys.argv[4]
ADDRESSES = sys.argv[5:]
BOTH = Qt.DropAction.CopyAction | Qt.DropAction.MoveAction


def note(line):
    with open(LOG, "a") as out:
        out.write(line + "\n")


def word(action):
    return {Qt.DropAction.MoveAction: "move", Qt.DropAction.CopyAction: "copy"}.get(action, "none")


class Files(QLabel):
    def dragEnterEvent(self, event):
        if event.mimeData().hasUrls():
            event.acceptProposedAction()

    def dragMoveEvent(self, event):
        event.acceptProposedAction()

    def dropEvent(self, event):
        paths = [url.toLocalFile() for url in event.mimeData().urls()]
        action = word(event.proposedAction())
        for path in paths:
            if action == "move":
                shutil.move(path, FOLDER)
            else:
                shutil.copy(path, FOLDER)
        event.acceptProposedAction()
        note(f"took {len(paths)} {action}")

    def mouseMoveEvent(self, event):
        if not ADDRESSES or not event.buttons() & Qt.MouseButton.LeftButton:
            return
        drag = QDrag(self)
        data = QMimeData()
        data.setUrls([QUrl.fromEncoded(uri.encode()) for uri in ADDRESSES])
        drag.setMimeData(data)
        note("gave " + word(drag.exec(BOTH, Qt.DropAction.CopyAction)))


app = QApplication(sys.argv[:1])
window = Files("Files")
window.setWindowTitle("Qt files")
window.setAcceptDrops(True)
window.setGeometry(X, Y, 360, 240)
window.show()
note("ready")
app.exec()
