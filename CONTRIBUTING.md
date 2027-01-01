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

## Running a smaller selection

Use the names in [tests/quick.tsv](tests/quick.tsv) for quick tests. The
build includes the helpers needed by the selection. A mistyped name fails
the whole selection.

```sh
make -j4 -f quick.mk quick ONLY='doc_commands/run ddc/run'
python3 tools/feature-suites.py --root . --list
python3 tools/feature-suites.py --root . --only battery.mk settings-frame.mk
```

For the full private sweep, run `make feature-suites`. The runner needs
Python 3.9 or later. It uses six lanes with 16 Make jobs each. Pass
`--lanes` and `--jobs` to the Python command to limit concurrency. See
`build/feature-suites/` for logs, including separate retries of failures.
The summary distinguishes missing tools from intentional exclusions.
Package tests run in the original Git checkout after the lanes finish.
They export committed sources and need the adjacent product repositories.

## Changing the build

* Keep one recipe for each shared output. Put program prerequisites in
  [mk/programs](mk/programs) and use them in both normal and staged builds.
  Shared test services live in [mk/fixtures](mk/fixtures). The compiler,
  sandbox and test helpers are in [mk/common](mk/common).
* Put ordinary tests in a shared fragment under [mk/suites](mk/suites)
  with the same subsystem and include requirements. For example, the
  [WM checks](mk/suites/wm/checks.mk) use the main Makefile. Scope options
  to their targets. Give suites with special setup their own file.
* Register the suite in [feature-suites.tsv](feature-suites.tsv). Keep its
  ID when moving it. Register each goal once per file.
  The runner loads each suite in its own Make process. Use `alone` for
  `-f FILE` or `paired` for `-f Makefile -f FILE`. Use `serial` for suites
  that need a separate invocation per goal. Add a reason for each
  `skip` or `known` row. Keep manual hardware tests out of the schedule.
* Retain documented root commands with a single include of the registered
  file. Internal includes and recursive Make calls should use the actual
  path. Keep `package.mk` and `keyring-agent.mk` available to source exports.
* Run `make build-system-test` to check registration, recipe owners, flags,
  ABI changes, and incremental rebuilds with a recording compiler. When
  changing coverage on purpose, review the runner's `--list` and `--table`
  outputs and update the expectations in [tests/build/suites.py](tests/build/suites.py).
