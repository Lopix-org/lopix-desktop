include Makefile

.PHONY: settings-changed changed-check
changed-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/settings/changed.fsc

settings-changed: changed-check build/changed-model
	$(PRIVATE) dbus-run-session -- /build/changed-model

build/changed-%: tests/settings_changed/%.fsc $(wildcard tests/settings_changed/*.fsc tests/arch_routes/* tests/integration/*.fsc tests/response/*.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-changed.mk | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
