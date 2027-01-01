include Makefile

# start-click
build/start-click: tests/start_click/run.fsc tests/start_click/multiple.conf tests/start_click/dual.conf tests/start_input/grab.fsc tests/integration/start_spots.fsc tests/integration/xlib.fsc tests/integration/picture.fsc tests/integration/process.fsc $(SHARED_INPUTS) mk/suites/start/checks.mk | build
	$(BUILD_TEST)

CLICK_BASE := $(foreach mode,plain composite,$(addprefix start-click-$(mode)-,burst release painted held))
CLICK_EXTRA := $(foreach mode,plain composite,$(addprefix start-click-$(mode)-,cancel compose multiple dual remapped double pending bound death))
.PHONY: start-click-extra $(CLICK_EXTRA)
start-click-extra: $(CLICK_EXTRA)

.PHONY: start-click-all $(CLICK_BASE)
start-click-all: $(CLICK_BASE)
CLICK_CASES := $(CLICK_BASE) $(CLICK_EXTRA)
$(CLICK_CASES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
$(filter start-click-composite-%,$(CLICK_CASES)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(CLICK_CASES): build/start-click build/lopix-shell build/lopix-session build/lopix-wm build/lopix-settings
	mkdir -p build/$@
	$(PRIVATE) timeout 30 dbus-run-session -- /build/start-click $(wordlist 3,4,$(subst -, ,$@))

# start-handoff
$(call test-program,start-handoff,start_handoff/run,tests/start_input/grab.fsc tests/integration/xlib.fsc tests/integration/process.fsc mk/suites/start/checks.mk)

HANDOFF = start-handoff start-handoff-hung-key start-handoff-hung-click start-handoff-hung-menu
.PHONY: start-handoff-all $(HANDOFF)
start-handoff-all: $(HANDOFF)
$(HANDOFF): build/start-handoff
	$(PRIVATE) timeout 20 dbus-run-session -- /build/start-handoff $@

# start-host
build/start-host-test: tests/start_host/run.fsc $(wildcard src/shell/*.fsc) $(SHARED_INPUTS) mk/suites/start/checks.mk | build
	$(SHELL_COMPILE) --check tests/start_host/run.fsc
	$(SHELL_COMPILE) -I tests tests/start_host/run.fsc -o $@

.PHONY: start-host start-host-check
start-host-check: $(LIB_INPUTS)
	$(SHELL_COMPILE) --check tests/start_host/run.fsc

start-host: build/start-host-test
	$(PRIVATE) timeout 60 /build/start-host-test

# start-input
build/start-input: tests/start_input/run.fsc tests/start_input/grab.fsc tests/integration/start_spots.fsc tests/integration/xlib.fsc tests/integration/process.fsc $(SHARED_INPUTS) mk/suites/start/checks.mk | build
	$(BUILD_TEST)

# Each case has its own bus, display and cold Shell. Use -k to collect all failures.
START_GAPS := burst 0 6 250
START_CASES := $(foreach gap,$(START_GAPS),$(foreach mode,plain composite,$(foreach key,F4 F5,start-input-$(gap)-$(mode)-$(key))))
EXTRA_CASES := $(foreach mode,plain composite,start-input-0-$(mode)-recovery start-input-0-$(mode)-full)
GUARD_SCENARIOS := session death shell held open chord overlap remap remapPaused solo soloExpiry soloHeld soloOpen soloDeath soloRemap early soloEarly
GUARD_CASES := $(foreach mode,plain composite,$(addprefix start-input-0-$(mode)-,$(GUARD_SCENARIOS)))
.PHONY: start-input-guarded $(GUARD_CASES)
start-input-guarded: $(GUARD_CASES)
.PHONY: start-input-extra $(EXTRA_CASES) start-input-delayed start-input-rapid $(START_CASES)
start-input-extra: $(EXTRA_CASES)
start-input-delayed: $(filter start-input-250-%,$(START_CASES))
start-input-rapid: $(filter-out start-input-250-%,$(START_CASES))

INPUT_CASES := $(START_CASES) $(EXTRA_CASES) $(GUARD_CASES)
COMPOSITE_CASES := $(filter $(foreach gap,$(START_GAPS),start-input-$(gap)-composite-%),$(INPUT_CASES))
$(COMPOSITE_CASES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(INPUT_CASES): build/start-input build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	$(PRIVATE) timeout 25 dbus-run-session -- /build/start-input $(wordlist 3,5,$(subst -, ,$@))

.PHONY: start-input-sync start-input-async
start-input-sync start-input-async: build/start-input
	$(PRIVATE) timeout 10 dbus-run-session -- /build/start-input 0 plain $(word 3,$(subst -, ,$@))

# start-missing-pin
MISS_HOST_INPUTS := tests/start_missing_pin/run.fsc tests/integration/xlib.fsc \
	$(wildcard src/shell/*.fsc) $(SHARED_INPUTS) mk/suites/start/checks.mk
MISS_OBSERVER_INPUTS := tests/start_missing_pin/observer.fsc tests/integration/xlib.fsc \
	tests/integration/process.fsc $(LIB_INPUTS) mk/suites/start/checks.mk
MISS_DRIVER_INPUTS := tests/start_missing_pin/driver.fsc tests/integration/xlib.fsc \
	tests/integration/process.fsc $(SHARED_INPUTS) mk/suites/start/checks.mk

build/start-missing-pin-host: $(MISS_HOST_INPUTS) | build
	$(SHELL_COMPILE) -I tests --check tests/start_missing_pin/run.fsc
	$(SHELL_COMPILE) -I tests tests/start_missing_pin/run.fsc -o $@

build/start-missing-pin: $(MISS_DRIVER_INPUTS) | build
	$(COMPILE) -I tests --check tests/start_missing_pin/driver.fsc
	$(COMPILE) -I tests tests/start_missing_pin/driver.fsc -o $@

build/start-missing-pin-observer: $(MISS_OBSERVER_INPUTS) | build
	$(COMPILE) -I tests --check tests/start_missing_pin/observer.fsc
	$(COMPILE) -I tests tests/start_missing_pin/observer.fsc -o $@

build/start-missing-pin-app: tests/start_missing_pin/app.fsc mk/suites/start/checks.mk | build
	$(COMPILE) --check tests/start_missing_pin/app.fsc
	$(COMPILE) tests/start_missing_pin/app.fsc -o $@

.PHONY: start-missing-pin-check start-missing-pin start-missing-pin-host \
	start-missing-pin-host-control start-missing-pin-control start-missing-pin-public

start-missing-pin-check: $(LIB_INPUTS)
	$(SHELL_COMPILE) -I tests --check tests/start_missing_pin/run.fsc
	$(COMPILE) -I tests --check tests/start_missing_pin/driver.fsc
	$(COMPILE) -I tests --check tests/start_missing_pin/observer.fsc
	$(COMPILE) --check tests/start_missing_pin/app.fsc

start-missing-pin-host: build/start-missing-pin-host build/lopix-session
	$(PRIVATE) timeout 120 dbus-run-session -- /build/start-missing-pin-host

# Disposable negative control; must exit nonzero on the failed assertion.
start-missing-pin-host-control: build/start-missing-pin-host
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-missing-pin-host failing-control

MISS_RUNTIME := build/start-missing-pin build/start-missing-pin-observer \
	build/start-missing-pin-app build/lopix-session build/lopix-shell build/lopix-wm \
	build/lopix-settings

start-missing-pin-public: $(MISS_RUNTIME)
	mkdir -p "$(GALLERY)/plain"
	$(PRIVATE) timeout 180 dbus-run-session -- /build/start-missing-pin plain

# Disposable public negative control; the observer asserts a deliberate fail
# after mounting the real Session and must exit nonzero.
start-missing-pin-control: $(MISS_RUNTIME)
	mkdir -p "$(GALLERY)/control"
	$(PRIVATE) timeout 120 dbus-run-session -- /build/start-missing-pin control

start-missing-pin: start-missing-pin-host start-missing-pin-public

start-missing-pin-public: GALLERY ?= $(CURDIR)/build/start-missing-pin-gallery
start-missing-pin-control: GALLERY ?= $(CURDIR)/build/start-missing-pin-gallery
start-missing-pin-public: PRIVATE_EXTRA = --bind "$(abspath $(GALLERY))/plain" /gallery
start-missing-pin-control: PRIVATE_EXTRA = --bind "$(abspath $(GALLERY))/control" /gallery

# start-places
.PHONY: start-places start-places-check
build/start-places-test: tests/start_places/run.fsc $(SHARED_INPUTS) mk/suites/start/checks.mk | build
	$(COMPILE) $< -o $@
start-places-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/start_places/run.fsc
start-places: build/start-places-test build/lopix-shell build/lopix-open-with build/lopix-wm
	$(PRIVATE) timeout 45 dbus-run-session -- /build/start-places-test
start-places: PRIVATE_EXTRA = --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_DATA_HOME /tmp/data \
	--setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local \
	--setenv XDG_CURRENT_DESKTOP Lopix

# start-power
SP_INPUTS = src/shell/start_power.fsc src/shell/power_state.fsc src/session/lifecycle_ctl.fsc src/session/lifecycle_check.fsc src/session/session_lifecycle.fsc src/session/lock_ctl.fsc src/session/lock_coordinator.fsc src/shared/power_inhibitors.fsc src/shared/power_actions.fsc tests/start_power/run.fsc tests/power_inhibitors/fixture.fsc tests/lock_ctl/mock_locker.fsc mk/suites/start/checks.mk $(SHARED_INPUTS)

.PHONY: start-power-check start-power-test
start-power-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/power_actions.fsc
	$(COMPILE) -I tests --check src/shell/start_power.fsc
	$(COMPILE) -I tests --check tests/start_power/run.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
	$(COMPILE) -I tests --check tests/lock_ctl/mock_locker.fsc
	! grep -q mock src/shell/start_power.fsc src/session/lock_ctl.fsc src/session/lifecycle_ctl.fsc
	$(SHELL_COMPILE) src/shell/main.fsc -o build/lopix-shell-check
	! strings build/lopix-shell-check | grep -q mock-bin

$(call test-program,sp-inhibitors-fixture,power_inhibitors/fixture,$(SP_INPUTS))

build/sp-stage:
	mkdir -p $@

build/sp-stage/lopix-locker: tests/lock_ctl/mock_locker.fsc $(SP_INPUTS) | build/sp-stage
	$(COMPILE) $< -o $@

build/sp-stage/start-power-test: tests/start_power/run.fsc $(SP_INPUTS) | build/sp-stage
	$(BUILD_TEST)

# The suite hides and restores its locker, so each run works on its own copy
# in the sandbox. A shared folder would let parallel runs move each other's.
start-power-test: build/power-bus.conf
start-power-test: start-power-check build/sp-inhibitors-fixture build/sp-stage/lopix-locker build/sp-stage/start-power-test
	$(PRIVATE) timeout 60 dbus-run-session -- sh -c "cp -r /build/sp-stage /tmp/sp-stage && exec /tmp/sp-stage/start-power-test"

# start-preferences
build/start-preferences-test: tests/start_preferences/run.fsc src/shared/start_preferences.fsc src/session/start_preferences.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/suites/start/checks.mk | build
	$(COMPILE) --check src/shared/start_preferences.fsc
	$(COMPILE) --check src/session/start_preferences.fsc
	$(COMPILE) --check tests/start_preferences/run.fsc
	$(COMPILE) $< -o $@

.PHONY: start-preferences start-preferences-check
start-preferences-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/start_preferences.fsc
	$(COMPILE) --check src/session/start_preferences.fsc
	$(COMPILE) --check tests/start_preferences/run.fsc

start-preferences: build/lopix-session build/start-preferences-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-preferences-test

# start-watch
.PHONY: start-watch-check start-watch-test
build/start-watch-test: tests/start_watch/run.fsc $(SHELL_INPUTS) mk/suites/start/checks.mk | build
	$(SHELL_COMPILE) --check $<
	$(SHELL_COMPILE) $< -o $@

start-watch-check: $(LIB_INPUTS)
	$(SHELL_COMPILE) --check tests/start_watch/run.fsc

start-watch-test: build/start-watch-test build/lopix-session
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-watch-test

# start-window-actions
.PHONY: start-window-actions-check start-window-actions start-window-actions-legacy start-window-actions-v5

start-window-actions-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/start_window_actions/run.fsc

build/start-window-actions-test: tests/start_window_actions/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) mk/suites/start/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

# With the compositor only: nothing here looks at the picture.
start-window-actions: start-window-actions-legacy start-window-actions-v5

start-window-actions-legacy start-window-actions-v5: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
start-window-actions-legacy start-window-actions-v5: build/start-window-actions-test build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-window-actions-test composite $(patsubst start-window-actions-%,%,$@)
