include Makefile

# task-actions
build/actions-test: tests/task_actions/run.fsc tests/task_actions/terminal.fsc tests/response/close.fsc tests/workflows/driver.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) mk/suites/task/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

CLOSE_TESTS = task-close task-sonic task-catalog
.PHONY: $(CLOSE_TESTS)
$(CLOSE_TESTS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv QT_QPA_PLATFORM xcb --setenv LIBGL_ALWAYS_SOFTWARE 1 --ro-bind "$(abspath $(COMPOSITE))" /composite
task-close: build/lopix-session build/lopix-wm
$(CLOSE_TESTS): build/actions-test build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/actions-test composite $(patsubst task-%,%,$@)

# task-cache
# The rules are in quick: tests/task_cache/pure.fsc and source.fsc.

TASK_CACHE_INPUTS = tests/task_cache/cold.fsc tests/task_cache/mapped.fsc \
	$(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) \
	$(wildcard src/shell/*.fsc) mk/suites/task/checks.mk

build/task-cache-cold: tests/task_cache/cold.fsc $(TASK_CACHE_INPUTS) | build
	$(CHECKED_TEST)

build/task-cache-mapped: tests/task_cache/mapped.fsc $(TASK_CACHE_INPUTS) | build
	$(CHECKED_TEST)

.PHONY: task-cache-check task-cache-cold \
	task-cache-mapped task-cache
task-cache-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/task_cache/cold.fsc
	$(COMPILE) -I tests --check tests/task_cache/mapped.fsc

task-cache-cold: build/task-cache-cold | build
	$(PRIVATE) timeout 60 /build/task-cache-cold snapshot
	$(PRIVATE) timeout 60 /build/task-cache-cold reuse
	$(PRIVATE) timeout 60 /build/task-cache-cold failed

task-cache-mapped: build/task-cache-mapped | build
	$(PRIVATE) timeout 30 /build/task-cache-mapped

task-cache: task-cache-check task-cache-cold \
	task-cache-mapped

# task-filter
# The rules alone are in quick: tests/task_filter/pure.fsc.

.PHONY: task-filter-test task-filter-live
task-filter-test: task-filter-live

task-filter-live: build/task-filter-live build/lopix-wm
	$(PRIVATE) timeout 35 dbus-run-session -- /build/task-filter-live

build/task-filter-live: tests/task_filter/live.fsc src/shell/task_filter.fsc \
                        src/shared/task_groups.fsc src/shared/workareas.fsc \
                        src/shared/workspaces.fsc $(wildcard tests/integration/*.fsc) \
                        $(LIB_INPUTS) mk/suites/task/checks.mk | build
	$(CHECKED_TEST)

# task-groups
# The rules alone are in quick: tests/task_groups/pure.fsc.

.PHONY: task-groups-test
task-groups-test: build/task-groups-live build/lopix-wm
	$(PRIVATE) timeout 35 dbus-run-session -- /build/task-groups-live

build/task-groups-live: tests/task_groups/live.fsc src/shared/task_groups.fsc mk/suites/task/checks.mk \
                       $(wildcard tests/integration/*.fsc) $(LIB_INPUTS) | build
	$(BUILD_TEST)

# task-icon-refresh
# Focused mapped task-icon refresh coverage for the legacy Classic panel and a
# v5 Tasks instance. Uses a private archive and its own gallery directory.
TASK_ICON_REFRESH_INPUTS = tests/task_icon_refresh/run.fsc \
	$(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) \
	$(wildcard src/shell/*.fsc) mk/suites/task/checks.mk

build/task-icon-refresh-test: $(TASK_ICON_REFRESH_INPUTS) | build
	$(CHECKED_TEST)

.PHONY: task-icon-refresh-check task-icon-refresh task-icon-refresh-legacy task-icon-refresh-v5
task-icon-refresh-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/main.fsc
	$(COMPILE) -I tests --check tests/task_icon_refresh/run.fsc

task-icon-refresh: task-icon-refresh-legacy task-icon-refresh-v5

task-icon-refresh-legacy: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-icon-refresh/legacy" /gallery
task-icon-refresh-legacy: build/task-icon-refresh-test build/lopix-shell build/lopix-wm | build
	mkdir -p build/task-icon-refresh/legacy
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-icon-refresh-test legacy

task-icon-refresh-v5: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-icon-refresh/v5" /gallery
task-icon-refresh-v5: build/task-icon-refresh-test build/lopix-shell build/lopix-wm | build
	mkdir -p build/task-icon-refresh/v5
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-icon-refresh-test v5

# task-live
.PHONY: task-live
task-live: build/task-live-test build/lopix-session build/lopix-wm build/lopix-shell | build
	mkdir -p build/task-live
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-live-test

build/task-live-test: tests/task_live/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) mk/suites/task/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

task-live: PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/task-live" /gallery

.PHONY: task-live-prefs
task-live-prefs: build/task-live-prefs-test build/lopix-session | build
	mkdir -p build/task-live-prefs
	$(PRIVATE) timeout 30 dbus-run-session -- /build/task-live-prefs-test

build/task-live-prefs-test: tests/task_live/prefs.fsc $(wildcard tests/integration/*.fsc) mk/suites/task/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

# task-picker-access
TASK_PICKER_ACCESS_INPUTS = src/shell/task_picker_access.fsc \
	$(wildcard src/shell/*.fsc) $(SHARED_INPUTS) mk/suites/task/checks.mk

$(call test-program,task-picker-access-host,task_picker_access/host,$(wildcard tests/task_picker_access/*.fsc) $(TASK_PICKER_ACCESS_INPUTS))

$(call test-program,task-picker-access-observer,task_picker_access/observer,$(wildcard tests/task_picker_access/*.fsc) $(wildcard tests/integration/*.fsc))

$(call test-program,task-picker-access-test,task_picker_access/run,$(wildcard tests/task_picker_access/*.fsc) $(wildcard tests/integration/*.fsc))

TASK_PICKER_ACCESS_BINS = build/task-picker-access-host build/task-picker-access-observer \
	build/task-picker-access-test

.PHONY: task-picker-access task-picker-access-check task-picker-access-plain \
	task-picker-access-composite
task-picker-access-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/task_picker_access.fsc
	$(COMPILE) --check src/shell/task_picker.fsc
	$(COMPILE) --check src/shell/task_picker_x11.fsc
	$(COMPILE) -I tests --check tests/task_picker_access/host.fsc
	$(COMPILE) -I tests --check tests/task_picker_access/observer.fsc
	$(COMPILE) -I tests --check tests/task_picker_access/run.fsc

task-picker-access-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-picker-access" /gallery
task-picker-access-plain: $(TASK_PICKER_ACCESS_BINS)
	mkdir -p build/task-picker-access
	$(PRIVATE) timeout 240 dbus-run-session -- /build/task-picker-access-test plain

task-picker-access-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-picker-access" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
task-picker-access-composite: $(TASK_PICKER_ACCESS_BINS)
	mkdir -p build/task-picker-access
	$(PRIVATE) timeout 240 dbus-run-session -- /build/task-picker-access-test composite

task-picker-access: task-picker-access-check task-picker-access-plain task-picker-access-composite

# task-picker-view
# The rules alone are in quick: tests/task_picker_view/pure.fsc.

PICKER_VIEW_SRC = src/shell/task_picker.fsc src/shell/task_picker_paint.fsc \
                  src/shell/task_picker_x11.fsc src/settings/popup_surface.fsc
PICKER_VIEW_PREVIEW = src/shared/window_capture.fsc src/shell/task_preview.fsc src/shell/task_preview_x11.fsc \
                      src/shell/task_preview_paint.fsc
PICKER_VIEW_FILTER = src/shell/task_filter.fsc src/shared/task_groups.fsc \
                     src/shared/workareas.fsc src/shared/workspaces.fsc
PICKER_VIEW_INPUTS = $(PICKER_VIEW_SRC) $(PICKER_VIEW_PREVIEW) $(PICKER_VIEW_FILTER)

.PHONY: task-picker-view-test task-picker-view-plain task-picker-view-composite
task-picker-view-test: task-picker-view-plain task-picker-view-composite

task-picker-view-plain task-picker-view-composite: PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite

task-picker-view-plain: build/task-picker-view-live | build
	mkdir -p build/task-picker-view-plain
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-picker-view-live plain

task-picker-view-composite: build/task-picker-view-live | build
	mkdir -p build/task-picker-view-composite
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-picker-view-live composite

build/task-picker-view-live: tests/task_picker_view/live.fsc \
                             $(wildcard tests/integration/*.fsc) $(PICKER_VIEW_INPUTS) \
                             $(LIB_INPUTS) mk/suites/task/checks.mk | build
	$(CHECKED_TEST)

# task-picker
.PHONY: task-picker-controls task-picker-baseline task-picker-test
.PHONY: task-picker-controls-plain task-picker-controls-composite
.PHONY: task-picker-baseline-plain task-picker-baseline-composite

task-picker-controls: task-picker-controls-plain task-picker-controls-composite
task-picker-baseline: task-picker-baseline-plain task-picker-baseline-composite
task-picker-test: task-picker-controls task-picker-baseline

PICKER_TESTS = task-picker-controls-plain task-picker-controls-composite \
               task-picker-baseline-plain task-picker-baseline-composite

$(PICKER_TESTS): PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/$@" /gallery
task-picker-controls-composite task-picker-baseline-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite

$(PICKER_TESTS): build/task-picker-live build/lopix-shell build/lopix-wm build/lopix-session | build
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-picker-live $(if $(filter task-picker-controls-%,$@),controls,preview) $(if $(filter %-composite,$@),composite,plain)

build/task-picker-live: tests/task_picker/cards.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/task/checks.mk | build
	$(CHECKED_TEST)

# task-pins
.PHONY: task-pins-check task-pins-test
build/task-pins-test: tests/task_pins/run.fsc $(SHELL_INPUTS) mk/suites/task/checks.mk | build
	$(SHELL_COMPILE) --check $<
	$(SHELL_COMPILE) $< -o $@

task-pins-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/task_pins.fsc
	$(COMPILE) --check src/session/task_pins.fsc
	$(SHELL_COMPILE) --check src/shell/task_pins.fsc
	$(SHELL_COMPILE) --check tests/task_pins/run.fsc

task-pins-test: task-pins-check build/task-pins-test build/lopix-session
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-pins-test

# task-preferences
build/task-preferences-run: tests/task_preferences/run.fsc src/shared/task_preferences.fsc src/session/task_preferences.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/suites/task/checks.mk | build
	$(COMPILE) --check src/shared/task_preferences.fsc
	$(COMPILE) --check src/session/task_preferences.fsc
	$(COMPILE) --check tests/task_preferences/run.fsc
	$(COMPILE) $< -o $@

.PHONY: task-preferences-check task-preferences-test
task-preferences-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/task_preferences.fsc
	$(COMPILE) --check src/session/task_preferences.fsc
	$(COMPILE) --check tests/task_preferences/run.fsc

task-preferences-test: task-preferences-check build/lopix-session build/task-preferences-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-preferences-run

# task-preview
# The rules alone are in quick: tests/task_preview/pure.fsc.

PREVIEW_INPUTS = src/shared/window_capture.fsc src/shell/task_preview.fsc src/shell/task_preview_x11.fsc src/shell/task_preview_paint.fsc
FILTER_INPUTS = src/shell/task_filter.fsc src/shared/task_groups.fsc src/shared/workareas.fsc src/shared/workspaces.fsc

.PHONY: task-preview task-preview-plain task-preview-composite
task-preview: task-preview-plain task-preview-composite

# Each live mode gets its own private display, HOME, TMPDIR and capture
# directory. The prebuilt compositor is read-only and only the composite
# mode starts it.
task-preview-plain task-preview-composite: PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite
task-preview-plain: build/task-preview-live | build
	mkdir -p build/task-preview-plain
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-preview-live plain

task-preview-composite: build/task-preview-live | build
	mkdir -p build/task-preview-composite
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-preview-live composite

build/task-preview-live: tests/task_preview/live.fsc $(wildcard tests/integration/*.fsc) $(PREVIEW_INPUTS) $(FILTER_INPUTS) $(LIB_INPUTS) mk/suites/task/checks.mk | build
	$(CHECKED_TEST)

# task-source
# The rules alone are in quick: tests/task_source/pure.fsc.

.PHONY: task-source-test task-source-live task-source-check
task-source-test: task-source-live

task-source-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/task_source.fsc
	$(COMPILE) --check src/shell/task_source_x11.fsc
	$(COMPILE) -I tests --check tests/task_source/live.fsc

task-source-live: build/task-source-live build/lopix-wm
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-source-live

build/task-source-live: tests/task_source/live.fsc src/shell/task_source.fsc \
                        src/shell/task_source_x11.fsc src/shell/tasks.fsc \
                        src/shell/spaces.fsc src/shell/task_filter.fsc \
                        src/shell/docks.fsc src/shell/catalog.fsc src/shell/platform.fsc \
                        $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) \
                        mk/suites/task/checks.mk | build
	$(CHECKED_TEST)

# task-strip-qa
# Independent public task-strip QA. Each target runs on a private Bubblewrap
# archive with its own gallery directory; use -j1 and lock broad gates.
.PHONY: task-strip-qa task-strip-qa-controls task-strip-qa-wired
task-strip-qa: task-strip-qa-controls task-strip-qa-wired

STRIPQA_BIN = build/task-strip-qa-live

$(STRIPQA_BIN): tests/task_strip_qa/run.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/task/checks.mk | build
	$(CHECKED_TEST)

task-strip-qa-controls task-strip-qa-wired: $(STRIPQA_BIN) build/lopix-session build/lopix-wm build/lopix-shell | build
	mkdir -p "build/$@"
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-strip-qa-live $(patsubst task-strip-qa-%,%,$@)

task-strip-qa-controls task-strip-qa-wired: PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/$@" /gallery

# task-transients
TRANSIENT_CASES := task-transients-folds task-transients-skips
.PHONY: task-transients $(TRANSIENT_CASES)
task-transients: $(TRANSIENT_CASES)
# Without movements: it waits for one change of the ground of Start, and a fade has many.
$(TRANSIENT_CASES): private PRIVATE_EXTRA = --setenv LOPIX_APP_MOTION 0 --bind "$(CURDIR)/build/$@-gallery" /gallery
$(TRANSIENT_CASES): task-transients-%: all build/task-transients-test
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-transients-test $(subst -, ,$*)

build/task-transients-test: tests/task_transients/run.fsc $(wildcard tests/integration/*.fsc) mk/suites/task/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)
