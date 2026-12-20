include Makefile

.PHONY: settings-recovery
settings-recovery: build/settings-recovery
	$(PRIVATE) timeout 45 dbus-run-session -- /build/settings-recovery

build/settings-recovery: tests/settings_recovery/run.fsc tests/integration/process.fsc tests/integration/xlib.fsc $(wildcard src/settings/*.fsc src/session/*.fsc) settings-recovery.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
