include Makefile

.PHONY: display-dock-check display-dock-test
build/display-dock-test: tests/display_dock/run.fsc src/session/display_profiles.fsc $(wildcard tests/integration/*.fsc) mk/suites/display/display-dock.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

display-dock-check: build/display-dock-test build/lopix-wm build/lopix-shell build/lopix-session
display-dock-test: display-dock-check
	$(PRIVATE) timeout 60 dbus-run-session -- /build/display-dock-test
