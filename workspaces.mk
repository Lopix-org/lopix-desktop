include Makefile

.PHONY: workspaces workspaces-plain workspaces-touch
workspaces: workspaces-plain workspaces-touch
workspaces-plain: build/workspaces build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 40 dbus-run-session -- /build/workspaces $@

build/workspaces: tests/workspaces/run.fsc tests/integration/xlib.fsc tests/workflows/driver.fsc $(SHARED_INPUTS) workspaces.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

# Swipes and the display of a touchscreen. The server is built from its sources,
# with the input that its own tests have in place of libinput.
LOPIX_SERVER_REPO ?= $(dir $(abspath $(LOPIX_LIBS_REPO)))lopix-server
workspaces-touch: build/touch-live build/touch-server build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 60 dbus-run-session -- /build/touch-live
build/touch-live: tests/touch_input/live.fsc tests/integration/xlib.fsc tests/workflows/driver.fsc $(SHARED_INPUTS) workspaces.mk | build
	$(COMPILE) -I tests $< -o $@
build/touch-server: tests/touch_input/server.fsc $(LOPIX_SERVER_REPO)/tests/scripted_input.fsc workspaces.mk | build
	$(FICSHC) -I $(LOPIX_SERVER_REPO)/src -I $(LOPIX_SERVER_REPO)/tests -I $(FICSH_ROOT) $(FLAGS) $< -o $@
