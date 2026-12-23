include Makefile

.PHONY: display-dock-check display-dock-test
build/display-dock-test: tests/display_dock/run.fsc src/session/display_profiles.fsc $(wildcard tests/integration/*.fsc) display-dock.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

display-dock-check: build/display-dock-test build/lopix-wm
display-dock-test: display-dock-check
	$(PRIVATE) timeout 45 dbus-run-session -- /build/display-dock-test
