#!/usr/bin/env python3
# A real text field of GTK: editor.py TITLE [TEXT]
# Ctrl+C and Ctrl+V are those of GTK. What is in it goes to /tmp/TITLE.
import os
import sys

import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk

title = sys.argv[1]


def save(buffer):
    text = buffer.get_text(buffer.get_start_iter(), buffer.get_end_iter(), True)
    with open("/tmp/%s.new" % title, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    os.rename("/tmp/%s.new" % title, "/tmp/%s" % title)


window = Gtk.Window(title=title, default_width=500, default_height=300)
view = Gtk.TextView()
view.get_buffer().connect("changed", save)
view.get_buffer().set_text(" ".join(sys.argv[2:]))
window.add(view)
window.connect("destroy", Gtk.main_quit)
window.show_all()
Gtk.main()
