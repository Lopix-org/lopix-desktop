include Makefile

# tray-embed
TRAY_EMBED_INPUTS = $(wildcard src/shell/tray_embed*.fsc) $(SHARED_INPUTS) mk/suites/tray/checks.mk
$(call test-program,tray-embed-test,tray_embed/run,$(wildcard tests/tray_embed/*.fsc) $(TRAY_EMBED_INPUTS))

.PHONY: tray-embed tray-embed-check tray-embed-plain tray-embed-composite
tray-embed-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_embed.fsc
	$(COMPILE) -I tests --check tests/tray_embed/xlib.fsc
	$(COMPILE) -I tests --check tests/tray_embed/fixture.fsc
	$(COMPILE) -I tests --check tests/tray_embed/run.fsc

tray-embed-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-embed" /gallery
tray-embed-plain: build/tray-embed-test
	mkdir -p build/tray-embed
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-embed-test plain

tray-embed-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-embed" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-embed-composite: build/tray-embed-test
	mkdir -p build/tray-embed
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-embed-test composite

tray-embed: tray-embed-check tray-embed-plain tray-embed-composite

# tray-host
TRAY_HOST_INPUTS = $(wildcard src/shell/tray_host*.fsc) src/shell/tray_connections.fsc \
	$(wildcard src/shell/tray_watch*.fsc) $(wildcard src/shell/tray_item*.fsc) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/tray/checks.mk
$(call test-program,tray-host-test,tray_host/run,$(wildcard tests/tray_host/*.fsc) $(TRAY_HOST_INPUTS))
$(call test-program,tray-host-red,tray_host/red,$(TRAY_HOST_INPUTS))

.PHONY: tray-host tray-host-check tray-host-red
tray-host-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_host.fsc
	$(COMPILE) -I tests --check tests/tray_host/fixture.fsc
	$(COMPILE) -I tests --check tests/tray_host/run.fsc
	$(COMPILE) -I tests --check tests/tray_host/red.fsc
tray-host-red: tray-host-check build/tray-host-fixture build/tray-host-red
	$(PRIVATE) timeout 55 dbus-run-session -- /build/tray-host-red

tray-host: tray-host-check build/tray-host-fixture build/tray-host-test build/tray-host-red
	$(PRIVATE) timeout 55 dbus-run-session -- /build/tray-host-test
	$(PRIVATE) timeout 55 dbus-run-session -- /build/tray-host-red

# tray-item
TRAY_INPUTS = $(wildcard src/shell/tray_item*.fsc) $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/tray/checks.mk
$(call test-program,tray-item-test,tray_item/run,$(wildcard tests/tray_item/*.fsc tests/bus_hold/*.fsc) $(TRAY_INPUTS))

.PHONY: tray-item tray-item-check
tray-item-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_item.fsc
	$(COMPILE) -I tests --check tests/tray_item/fixture.fsc
	$(COMPILE) -I tests --check tests/tray_item/run.fsc
tray-item: tray-item-check build/tray-item-fixture build/tray-item-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/tray-item-test

# tray-live
TRAY_LIVE_INPUTS = $(wildcard src/shell/tray_live*.fsc) $(wildcard src/shell/tray_host*.fsc) src/shell/tray_connections.fsc \
	$(wildcard src/shell/tray_watch*.fsc) $(wildcard src/shell/tray_item*.fsc) \
	$(wildcard src/shell/tray_menu*.fsc) $(wildcard src/shell/tray_view*.fsc) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/tray/checks.mk

build/tray-live-host-fixture: tests/tray_host/fixture.fsc \
	$(wildcard src/shell/tray_host*.fsc) src/shell/tray_connections.fsc $(wildcard src/shell/tray_watch*.fsc) \
	$(wildcard src/shell/tray_item*.fsc) $(SHARED_INPUTS) mk/suites/tray/checks.mk | build
	$(BUILD_TEST)

build/tray-live-menu-fixture: tests/tray_menu/fixture.fsc \
	$(wildcard src/shell/tray_menu*.fsc) $(wildcard src/shell/tray_item*.fsc) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/tray/checks.mk | build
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

# tray-menu
TRAY_MENU_INPUTS = $(wildcard src/shell/tray_menu*.fsc) $(wildcard src/shell/tray_item*.fsc) $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/tray/checks.mk
$(call test-program,tray-menu-test,tray_menu/run,$(wildcard tests/tray_menu/*.fsc tests/bus_hold/*.fsc) $(TRAY_MENU_INPUTS))

.PHONY: tray-menu tray-menu-check
tray-menu-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_menu.fsc
	$(COMPILE) -I tests --check tests/tray_menu/fixture.fsc
	$(COMPILE) -I tests --check tests/tray_menu/run.fsc
tray-menu: tray-menu-check build/tray-menu-fixture build/tray-menu-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/tray-menu-test

# tray-popup
TRAY_POPUP_INPUTS = $(wildcard src/shell/tray_popup*.fsc) $(wildcard src/shell/tray_menu*.fsc) \
	$(wildcard src/shell/tray_item*.fsc) $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/tray/checks.mk

$(call test-program,tray-popup-fixture,tray_menu/fixture,$(TRAY_POPUP_INPUTS))

$(call test-program,tray-popup-test,tray_popup/run,$(wildcard tests/tray_popup/*.fsc) $(TRAY_POPUP_INPUTS))

.PHONY: tray-popup tray-popup-check tray-popup-plain tray-popup-composite
tray-popup-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_popup.fsc
	$(COMPILE) -I tests --check tests/tray_popup/xlib.fsc
	$(COMPILE) -I tests --check tests/tray_popup/run.fsc

tray-popup: tray-popup-check build/tray-popup-fixture build/tray-popup-test tray-popup-plain tray-popup-composite

tray-popup-plain: build/tray-popup-fixture build/tray-popup-test
	mkdir -p build/tray-popup
	$(PRIVATE) timeout 60 dbus-run-session -- /build/tray-popup-test plain
tray-popup-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-popup" /gallery

tray-popup-composite: build/tray-popup-fixture build/tray-popup-test
	mkdir -p build/tray-popup
	$(PRIVATE) timeout 90 dbus-run-session -- /build/tray-popup-test composite
tray-popup-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-popup" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite

# tray-view
TRAY_VIEW_INPUTS = $(wildcard src/shell/tray_view*.fsc) $(SHARED_INPUTS) mk/suites/tray/checks.mk
TRAY_VIEW_TEST_INPUTS = $(wildcard tests/tray_view/*.fsc) $(TRAY_VIEW_INPUTS)

$(call test-program,tray-view-fixture,tray_view/fixture,mk/suites/tray/checks.mk)

$(call test-program,tray-view-host,tray_view/host,$(TRAY_VIEW_INPUTS))

$(call test-program,tray-view-observer,tray_view/observer,$(TRAY_VIEW_INPUTS))

$(call test-program,tray-view-test,tray_view/run,$(TRAY_VIEW_TEST_INPUTS) $(wildcard tests/integration/*.fsc))

TRAY_VIEW_BINS = build/tray-view-fixture build/tray-view-host build/tray-view-observer build/tray-view-test

.PHONY: tray-view tray-view-check tray-view-plain tray-view-composite
tray-view-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_view.fsc
	$(COMPILE) -I tests --check tests/tray_view/fixture.fsc
	$(COMPILE) -I tests --check tests/tray_view/host.fsc
	$(COMPILE) -I tests --check tests/tray_view/observer.fsc
	$(COMPILE) -I tests --check tests/tray_view/run.fsc

tray-view-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-view" /gallery
tray-view-plain: $(TRAY_VIEW_BINS)
	mkdir -p build/tray-view
	$(PRIVATE) timeout 180 dbus-run-session -- /build/tray-view-test plain

tray-view-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-view" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-view-composite: $(TRAY_VIEW_BINS)
	mkdir -p build/tray-view
	$(PRIVATE) timeout 180 dbus-run-session -- /build/tray-view-test composite

tray-view: tray-view-check tray-view-plain tray-view-composite

# tray-watch
TRAY_WATCH_INPUTS = $(wildcard src/shell/tray_watch*.fsc) $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/tray/checks.mk
$(call test-program,tray-watch-test,tray_watch/run,$(wildcard tests/tray_watch/*.fsc tests/bus_hold/*.fsc) $(TRAY_WATCH_INPUTS))

.PHONY: tray-watch tray-watch-check
tray-watch-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_watch.fsc
	$(COMPILE) -I tests --check tests/tray_watch/run.fsc
tray-watch: tray-watch-check build/tray-watch-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/tray-watch-test
