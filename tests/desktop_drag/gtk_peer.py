#!/usr/bin/env python3
"""A GTK program that drags files like a file manager.

gtk_peer.py X Y FOLDER LOG [URI...]: what is dropped on the window goes to
FOLDER, and a drag out of the window offers the addresses. Each end of a drag is
a line in LOG.
"""
import os
import shutil
import sys
import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, Gio, Gtk

X, Y, FOLDER, LOG = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3], sys.argv[4]
ADDRESSES = sys.argv[5:]
BOTH = Gdk.DragAction.COPY | Gdk.DragAction.MOVE
FILES = [Gtk.TargetEntry.new("text/uri-list", 0, 0)]


def note(line):
    with open(LOG, "a") as out:
        out.write(line + "\n")


def word(action):
    if action & Gdk.DragAction.MOVE:
        return "move"
    if action & Gdk.DragAction.COPY:
        return "copy"
    return "none"


def received(_widget, context, _x, _y, data, _info, time):
    action = word(context.get_selected_action())
    paths = [Gio.File.new_for_uri(uri).get_path() for uri in data.get_uris()]
    for path in paths:
        if action == "move":
            shutil.move(path, FOLDER)
        else:
            shutil.copy(path, FOLDER)
    note(f"took {len(paths)} {action}")
    context.finish(bool(paths), False, time)


window = Gtk.Window(title="GTK files")
window.set_default_size(360, 240)
# GTK counts in units that are larger on a large desktop, the test in pixels.
window.move(X // window.get_scale_factor(), Y // window.get_scale_factor())
box = Gtk.EventBox()
box.add(Gtk.Label(label="Files"))
window.add(box)
window.drag_dest_set(Gtk.DestDefaults.ALL, FILES, BOTH)
window.connect("drag-data-received", received)
if ADDRESSES:
    box.drag_source_set(Gdk.ModifierType.BUTTON1_MASK, FILES, BOTH)
    box.connect("drag-data-get", lambda _w, _c, data, _i, _t: data.set_uris(ADDRESSES))
    box.connect("drag-data-delete", lambda _w, _c: note("delete"))
    box.connect("drag-failed", lambda _w, _c, _r: note("failed"))
    box.connect("drag-end", lambda _w, c: note("gave " + word(c.get_selected_action())))
window.connect("destroy", Gtk.main_quit)
window.show_all()
note("ready")
Gtk.main()
os._exit(0)
