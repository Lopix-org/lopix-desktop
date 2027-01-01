include Makefile

.PHONY: settings-controller
settings-controller: build/settings-controller build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 60 dbus-run-session -- /build/settings-controller

build/settings-controller: tests/settings_controller/run.fsc $(wildcard tests/arch_routes/* tests/integration/*.fsc src/settings/*.fsc src/session/*.fsc) src/shell/search.fsc mk/suites/settings/settings-controller.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
