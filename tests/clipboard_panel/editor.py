#!/usr/bin/env python3
# A real text field of GTK: editor.py TITLE [TEXT]
# Ctrl+C and Ctrl+V are those of GTK. What is in it goes to /tmp/TITLE. A
# picture that is pasted goes to /tmp/TITLE.png and files to /tmp/TITLE.files, as
# the bytes that GTK got.
import os
import sys

import gi
gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, Gtk

title = sys.argv[1]


def save(buffer):
    text = buffer.get_text(buffer.get_start_iter(), buffer.get_end_iter(), True)
    with open("/tmp/%s.new" % title, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    os.rename("/tmp/%s.new" % title, "/tmp/%s" % title)


def paste(view):
    clipboard = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)
    for kind, end in (("image/png", "png"), ("text/uri-list", "files")):
        got = clipboard.wait_for_contents(Gdk.Atom.intern(kind, False))
        if got is None:
            continue
        with open("/tmp/%s.new" % title, "wb") as f:
            f.write(got.get_data())
        os.rename("/tmp/%s.new" % title, "/tmp/%s.%s" % (title, end))
        view.stop_emission_by_name("paste-clipboard")
        return


window = Gtk.Window(title=title, default_width=500, default_height=300)
view = Gtk.TextView()
view.get_buffer().connect("changed", save)
view.get_buffer().set_text(" ".join(sys.argv[2:]))
view.connect("paste-clipboard", paste)
window.add(view)
window.connect("destroy", Gtk.main_quit)
window.show_all()
Gtk.main()
