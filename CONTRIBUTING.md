# Contributing to Lopix Desktop

Keep window management independent of Settings and the shell. Session owns writes to desktop preferences. Exercise window or focus changes through a separate X11 client.

Use the compiler and prerequisites in the [build guide](README.md). Run
the relevant tests in a disposable environment. Keep your own X11 session,
session bus, files and hardware separate from integration tests.

```sh
make -j4 -f quick.mk quick
make test integration
```

Keep each change focused. Explain the behavior that changed, how to
reproduce it, which checks passed and what remains untested. For a UI
change, include a screenshot made with sample data.
