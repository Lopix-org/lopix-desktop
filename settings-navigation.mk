include Makefile

.PHONY: settings-navigation
settings-navigation: build/settings-navigation
	$(PRIVATE) dbus-run-session -- /build/settings-navigation

build/settings-navigation: tests/settings_navigation/run.fsc src/settings/navigation.fsc settings-navigation.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@
