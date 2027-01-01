include Makefile

.PHONY: workspaces workspaces-plain workspaces-touch
workspaces: workspaces-plain workspaces-touch
workspaces-plain: build/workspaces build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 40 dbus-run-session -- /build/workspaces $@

build/workspaces: tests/workspaces/run.fsc tests/integration/xlib.fsc tests/workflows/driver.fsc $(SHARED_INPUTS) mk/suites/wm/workspaces.mk | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

# Swipes and the display of a touchscreen.
workspaces-touch: build/touch-live build/touch-server build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 60 dbus-run-session -- /build/touch-live
$(call test-program,touch-live,touch_input/live,tests/integration/xlib.fsc tests/workflows/driver.fsc mk/suites/wm/workspaces.mk)
