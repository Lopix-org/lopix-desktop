include Makefile

MONITOR_CASES := monitors-two monitors-three monitors-walls
.PHONY: monitors $(MONITOR_CASES)
monitors: $(MONITOR_CASES)
$(MONITOR_CASES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(MONITOR_CASES): build/lopix-wm build/lopix-shell
monitors-two: build/monitor-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/monitor-test
monitors-three: build/monitor-test build/lopix-screenshot
	$(PRIVATE) timeout 45 dbus-run-session -- /build/monitor-test three
# The wallpaper, from Session to the screen.
monitors-walls: build/monitor-walls build/lopix-session
	$(PRIVATE) timeout 60 dbus-run-session -- /build/monitor-walls

build/monitor-test: tests/monitors/run.fsc $(wildcard tests/integration/*.fsc) mk/suites/display/monitors.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
$(call test-program,monitor-walls,monitors/walls,$(wildcard tests/integration/*.fsc) mk/suites/display/monitors.mk)
