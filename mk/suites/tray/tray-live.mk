include Makefile

TRAY_LIVE_INPUTS = $(wildcard src/shell/tray_live*.fsc) $(wildcard src/shell/tray_host*.fsc) \
	$(wildcard src/shell/tray_watch*.fsc) $(wildcard src/shell/tray_item*.fsc) \
	$(wildcard src/shell/tray_menu*.fsc) $(wildcard src/shell/tray_view*.fsc) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/tray/tray-live.mk

build/tray-live-host-fixture: tests/tray_host/fixture.fsc \
	$(wildcard src/shell/tray_host*.fsc) $(wildcard src/shell/tray_watch*.fsc) \
	$(wildcard src/shell/tray_item*.fsc) $(SHARED_INPUTS) mk/suites/tray/tray-live.mk | build
	$(BUILD_TEST)

build/tray-live-menu-fixture: tests/tray_menu/fixture.fsc \
	$(wildcard src/shell/tray_menu*.fsc) $(wildcard src/shell/tray_item*.fsc) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/tray/tray-live.mk | build
	$(BUILD_TEST)

build/tray-live-test: tests/tray_live/run.fsc $(wildcard tests/tray_live/*.fsc) \
	$(TRAY_LIVE_INPUTS) | build
	$(BUILD_TEST)

.PHONY: tray-live tray-live-check
tray-live-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_live.fsc
	$(COMPILE) -I tests --check tests/tray_live/run.fsc

tray-live: tray-live-check build/tray-live-host-fixture build/tray-live-menu-fixture build/tray-live-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/tray-live-test
