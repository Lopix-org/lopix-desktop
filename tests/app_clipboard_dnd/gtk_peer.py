#!/usr/bin/env python3
import hashlib
import signal
import sys
import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GdkX11", "3.0")
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import Gdk, GdkPixbuf, GdkX11, GLib, Gtk


def run_copy(kind, payload_path, store):
    data = open(payload_path, "rb").read()
    cb = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)
    win = None

    if kind == "unicode":
        cb.set_text(data.decode("utf-8"), -1)
        if store:
            cb.set_can_store([Gtk.TargetEntry.new("UTF8_STRING", 0, 0)])
            cb.store()
    elif kind == "png" and not store:
        # Use raw selection-get so SHA-256 checks byte-exact INCR transfer.
        win = Gtk.Invisible()
        win.realize()
        cb_atom = Gdk.SELECTION_CLIPBOARD
        Gtk.selection_add_target(win, cb_atom, Gdk.Atom.intern("image/png", False), 3)

        def on_get(_w, sel, info, _t):
            if info == 3:
                sel.set(Gdk.Atom.intern("image/png", False), 8, data)

        win.connect("selection-get", on_get)
        if not Gtk.selection_owner_set(win, cb_atom, Gdk.CURRENT_TIME):
            print("GTK_SET_FAILED", flush=True)
            sys.exit(1)
    elif kind == "png" and store:
        loader = GdkPixbuf.PixbufLoader.new_with_type("png")
        loader.write(data)
        loader.close()
        pb = loader.get_pixbuf()
        cb.set_image(pb)
        cb.set_can_store([Gtk.TargetEntry.new("image/png", 0, 0)])
        cb.store()
    elif kind in ("uris", "secret"):
        win = Gtk.Invisible()
        win.realize()
        cb_atom = Gdk.SELECTION_CLIPBOARD
        if kind == "uris":
            Gtk.selection_add_target(win, cb_atom, Gdk.Atom.intern("text/uri-list", False), 4)
        else:
            Gtk.selection_add_target(win, cb_atom, Gdk.Atom.intern("UTF8_STRING", False), 1)
            Gtk.selection_add_target(win, cb_atom, Gdk.Atom.intern("x-kde-passwordManagerHint", False), 2)

        def on_get(_w, sel, info, _t):
            if info == 1:
                sel.set(Gdk.Atom.intern("UTF8_STRING", False), 8, data)
            elif info == 2:
                sel.set(Gdk.Atom.intern("x-kde-passwordManagerHint", False), 8, b"secret")
            elif info == 4:
                sel.set(Gdk.Atom.intern("text/uri-list", False), 8, data)

        win.connect("selection-get", on_get)
        ts = GdkX11.x11_get_server_time(win.get_window())
        if not Gtk.selection_owner_set(win, cb_atom, ts):
            print("GTK_SET_FAILED", flush=True)
            sys.exit(1)
        if store:
            mgr_atom = Gdk.Atom.intern("CLIPBOARD_MANAGER", False)
            save_atom = Gdk.Atom.intern("SAVE_TARGETS", False)
            Gtk.selection_convert(win, mgr_atom, save_atom, ts)
    else:
        sys.exit(2)

    if store:
        def finish():
            Gtk.main_quit()
            return False
        GLib.timeout_add(700, finish)
        print("GTK_STORING", flush=True)
        Gtk.main()
        print("GTK_EXIT_DONE", flush=True)
        return

    signal.signal(signal.SIGTERM, lambda *_: Gtk.main_quit())
    print("GTK_READY", flush=True)
    Gtk.main()


def run_paste(kind, out_path):
    cb = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)
    atom_name = {
        "unicode": "UTF8_STRING",
        "png": "image/png",
        "uris": "text/uri-list",
    }[kind]
    sel = cb.wait_for_contents(Gdk.Atom.intern(atom_name, False))
    if sel is None:
        print("GTK_EMPTY", flush=True)
        sys.exit(3)
    raw = sel.get_data()
    with open(out_path, "wb") as f:
        f.write(raw)
    print(f"GTK_GOT len={len(raw)} sha256={hashlib.sha256(raw).hexdigest()}", flush=True)


def main():
    cmd = sys.argv[1]
    if cmd == "copy-hold":
        run_copy(sys.argv[2], sys.argv[3], False)
    elif cmd == "copy-store-exit":
        run_copy(sys.argv[2], sys.argv[3], True)
    elif cmd == "paste":
        run_paste(sys.argv[2], sys.argv[3])
    else:
        sys.exit(2)


if __name__ == "__main__":
    main()
