include Makefile

TRAY_WATCH_INPUTS = $(wildcard src/shell/tray_watch*.fsc) $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) tray-watch.mk
build/tray-watch-test: tests/tray_watch/run.fsc $(wildcard tests/tray_watch/*.fsc tests/bus_hold/*.fsc) $(TRAY_WATCH_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: tray-watch tray-watch-check
tray-watch-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_watch.fsc
	$(COMPILE) -I tests --check tests/tray_watch/run.fsc
tray-watch: tray-watch-check build/tray-watch-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/tray-watch-test
