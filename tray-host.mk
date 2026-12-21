include Makefile

TRAY_HOST_INPUTS = $(wildcard src/shell/tray_host*.fsc) \
	$(wildcard src/shell/tray_watch*.fsc) $(wildcard src/shell/tray_item*.fsc) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) tray-host.mk
build/tray-host-fixture: tests/tray_host/fixture.fsc $(TRAY_HOST_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/tray-host-test: tests/tray_host/run.fsc $(wildcard tests/tray_host/*.fsc) $(TRAY_HOST_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/tray-host-red: tests/tray_host/red.fsc $(TRAY_HOST_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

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
