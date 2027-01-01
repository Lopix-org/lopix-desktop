# Lopix Desktop

Lopix is an X11 desktop for x86-64 Linux. Arrange windows across workspaces,
put a taskbar on each monitor and change the look of the desktop in Settings.

**Development build.** The easiest way to try Lopix is in a window on your
current desktop. The demo needs no installation. For an installed session,
start with the [desktop guide](docs/guide.md).

## Try Lopix in a window

Use adjacent Git checkouts of `lopix-desktop`, `lopix-libs` and
`lopix-server`. The library checkout must contain the revision in
[dependencies.lock](dependencies.lock). You’ll need Git, tar, GNU Make and
FicshScript 26.3.4.2 with its matching standard library. Check
[manifest.toml](manifest.toml) for the X11, graphics and system libraries.

Run these commands in `lopix-desktop` from a local X11 session. Set
`FICSH_ROOT` to the directory containing `std/` and `build/ficshc`.

```sh
export FICSH_ROOT=/path/to/FicshScript
make -C ../lopix-server -j4
make -j4 -f demo.mk demo
```

Wait for `lopix-demo: ready`, click inside the window and press **F4**.
Type **settings** and press **Enter**. Try changing the accent color,
then drag the window to the left edge to snap it into place.

Closing the outer window ends the demo and discards its files and preferences.
The launcher keeps a log in `build/demo.log`. Review it before sharing.
The demo has a limited app menu and no host network or system bus.

| If you see this | What to check |
| --- | --- |
| Missing X11 socket or authority | Use a local display such as `:0` with a filesystem socket under `/tmp/.X11-unix`. The launcher reads `XAUTHORITY` or `~/.Xauthority`. |
| The sandbox cannot start | The demo needs nested Bubblewrap namespaces, a merged `/usr`, `dbus-run-session` and `dbus-daemon`. |
| A shortcut acts on the outer window | Click the **L** on the taskbar and use the window controls inside the demo. |
| No shadows or blur | Build the adjacent `lopix-composite` project, then run `build/lopix-demo --composite` from this directory. |

## Build and test

For a build without launching a session, run `make -j4`. Executables go
in `build/`. Set `FICSHC` to override the compiler and `LOPIX_LIBS_REPO`
to use another library checkout. Desktop targets default to
`libcrypto.so.3`. Use `CRYPTO_ABI=4` on systems with `libcrypto.so.4`.

```sh
make -j4 -f quick.mk quick
make check test
make integration
```

Quick tests run without a display. Integration tests start a separate X11
session with the prebuilt server. See [Contributing](CONTRIBUTING.md)
for test guidance and [Packaging](docs/packaging.md) for distribution builds.

## License

Copyright © 2026 Gavin X. Original code, documentation and reusable artwork
are licensed under [GPL-3.0-only](LICENSE). See [NOTICE](NOTICE) for
logo and wordmark permissions and third-party terms.
