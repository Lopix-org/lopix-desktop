include Makefile

.PHONY: settings-owner
settings-owner: build/settings-owner build/lopix-session
	$(PRIVATE) timeout 25 dbus-run-session -- /build/settings-owner

build/settings-owner: tests/settings_owner/run.fsc tests/integration/process.fsc tests/integration/xlib.fsc mk/suites/settings/settings-owner.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
