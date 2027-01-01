include Makefile

build/settings-startup build/settings-no-display: build/settings-%: tests/settings_startup/%.fsc mk/suites/settings/settings-startup.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

.PHONY: settings-startup
settings-startup: build/lopix-settings build/settings-startup build/settings-no-display
	$(PRIVATE) timeout 20 dbus-run-session -- /build/settings-startup
	$(PRIVATE) timeout 15 dbus-run-session -- /build/settings-no-display
