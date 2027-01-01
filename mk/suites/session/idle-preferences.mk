include Makefile

build/idle-preferences-run: tests/idle_preferences/run.fsc src/shared/idle_preferences.fsc src/session/idle_preferences.fsc src/session/power_idle.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/suites/session/idle-preferences.mk | build
	$(COMPILE) --check src/shared/idle_preferences.fsc
	$(COMPILE) --check src/session/idle_preferences.fsc
	$(COMPILE) --check tests/idle_preferences/run.fsc
	$(COMPILE) $< -o $@

.PHONY: idle-preferences-check idle-preferences-test
idle-preferences-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/idle_preferences.fsc
	$(COMPILE) --check src/session/idle_preferences.fsc
	$(COMPILE) --check tests/idle_preferences/run.fsc

idle-preferences-test: idle-preferences-check build/lopix-session build/idle-preferences-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/idle-preferences-run
