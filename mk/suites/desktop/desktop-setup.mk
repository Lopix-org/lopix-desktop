include Makefile

DESKTOP_SETUP_INPUTS = $(wildcard src/session/*.fsc src/settings/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/desktop-setup.mk

.PHONY: desktop-setup-check desktop-setup-test desktop-setup-shell
desktop-setup-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/setup.fsc
	$(COMPILE) --check src/session/setup_service.fsc
	$(COMPILE) --check src/settings/setups.fsc

build/desktop-setup-test: $(wildcard tests/desktop_setup/*.fsc tests/integration/*.fsc) $(DESKTOP_SETUP_INPUTS) | build
	$(COMPILE) -I tests --check tests/desktop_setup/run.fsc
	$(COMPILE) -I tests tests/desktop_setup/run.fsc -o $@

desktop-setup-test: desktop-setup-check build/lopix-session build/desktop-setup-test
	$(PRIVATE) timeout 240 dbus-run-session -- /build/desktop-setup-test

# The same requests with a window manager, a Shell and a keyboard.
desktop-setup-shell: build/lopix-session build/lopix-wm build/lopix-shell build/desktop-setup-test
	$(PRIVATE) timeout 90 dbus-run-session -- /build/desktop-setup-test shell
