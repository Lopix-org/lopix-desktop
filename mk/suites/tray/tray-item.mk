include Makefile

TRAY_INPUTS = $(wildcard src/shell/tray_item*.fsc) $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/tray/tray-item.mk
$(call test-program,tray-item-test,tray_item/run,$(wildcard tests/tray_item/*.fsc tests/bus_hold/*.fsc) $(TRAY_INPUTS))

.PHONY: tray-item tray-item-check
tray-item-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_item.fsc
	$(COMPILE) -I tests --check tests/tray_item/fixture.fsc
	$(COMPILE) -I tests --check tests/tray_item/run.fsc
tray-item: tray-item-check build/tray-item-fixture build/tray-item-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/tray-item-test
