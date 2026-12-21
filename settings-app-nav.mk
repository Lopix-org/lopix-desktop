include Makefile

.PHONY: settings-app-nav
settings-app-nav: build/settings-app-nav build/lopix-session
	$(PRIVATE) timeout 30 dbus-run-session -- /build/settings-app-nav

build/settings-app-nav: tests/settings_app_nav/run.fsc $(wildcard tests/integration/*.fsc src/settings/*.fsc) settings-app-nav.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
