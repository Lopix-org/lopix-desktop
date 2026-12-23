include Makefile

TRAY_MENU_INPUTS = $(wildcard src/shell/tray_menu*.fsc) $(wildcard src/shell/tray_item*.fsc) $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) tray-menu.mk
build/tray-menu-fixture: tests/tray_menu/fixture.fsc $(TRAY_MENU_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/tray-menu-test: tests/tray_menu/run.fsc $(wildcard tests/tray_menu/*.fsc tests/bus_hold/*.fsc) $(TRAY_MENU_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: tray-menu tray-menu-check
tray-menu-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_menu.fsc
	$(COMPILE) -I tests --check tests/tray_menu/fixture.fsc
	$(COMPILE) -I tests --check tests/tray_menu/run.fsc
tray-menu: tray-menu-check build/tray-menu-fixture build/tray-menu-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/tray-menu-test
