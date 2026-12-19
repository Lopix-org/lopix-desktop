include Makefile

.PHONY: workspaces workspaces-plain workspaces-composite
workspaces: workspaces-plain workspaces-composite
workspaces-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
workspaces-plain workspaces-composite: build/workspaces build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 40 dbus-run-session -- /build/workspaces $@

build/workspaces: tests/workspaces/run.fsc tests/integration/xlib.fsc tests/workflows/driver.fsc $(SHARED_INPUTS) workspaces.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
