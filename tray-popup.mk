include Makefile

TRAY_POPUP_INPUTS = $(wildcard src/shell/tray_popup*.fsc) $(wildcard src/shell/tray_menu*.fsc) \
	$(wildcard src/shell/tray_item*.fsc) $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) tray-popup.mk

build/tray-popup-fixture: tests/tray_menu/fixture.fsc $(TRAY_POPUP_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-popup-test: tests/tray_popup/run.fsc $(wildcard tests/tray_popup/*.fsc) $(TRAY_POPUP_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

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
