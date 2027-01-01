include Makefile

.PHONY: settings-registry
settings-registry: build/settings-registry build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 45 dbus-run-session -- /build/settings-registry

build/settings-registry: tests/settings_registry/run.fsc tests/integration/process.fsc tests/integration/xlib.fsc $(wildcard src/settings/*.fsc src/session/*.fsc) mk/suites/settings/settings-registry.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
