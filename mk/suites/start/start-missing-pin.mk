include Makefile

MISS_HOST_INPUTS := tests/start_missing_pin/run.fsc tests/integration/xlib.fsc \
	$(wildcard src/shell/*.fsc) $(SHARED_INPUTS) mk/suites/start/start-missing-pin.mk
MISS_OBSERVER_INPUTS := tests/start_missing_pin/observer.fsc tests/integration/xlib.fsc \
	tests/integration/process.fsc $(LIB_INPUTS) mk/suites/start/start-missing-pin.mk
MISS_DRIVER_INPUTS := tests/start_missing_pin/driver.fsc tests/integration/xlib.fsc \
	tests/integration/process.fsc $(SHARED_INPUTS) mk/suites/start/start-missing-pin.mk

build/start-missing-pin-host: $(MISS_HOST_INPUTS) | build
	$(SHELL_COMPILE) -I tests --check tests/start_missing_pin/run.fsc
	$(SHELL_COMPILE) -I tests tests/start_missing_pin/run.fsc -o $@

build/start-missing-pin: $(MISS_DRIVER_INPUTS) | build
	$(COMPILE) -I tests --check tests/start_missing_pin/driver.fsc
	$(COMPILE) -I tests tests/start_missing_pin/driver.fsc -o $@

build/start-missing-pin-observer: $(MISS_OBSERVER_INPUTS) | build
	$(COMPILE) -I tests --check tests/start_missing_pin/observer.fsc
	$(COMPILE) -I tests tests/start_missing_pin/observer.fsc -o $@

build/start-missing-pin-app: tests/start_missing_pin/app.fsc mk/suites/start/start-missing-pin.mk | build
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
