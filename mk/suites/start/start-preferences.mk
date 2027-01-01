include Makefile

build/start-preferences-test: tests/start_preferences/run.fsc src/shared/start_preferences.fsc src/session/start_preferences.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/suites/start/start-preferences.mk | build
	$(COMPILE) --check src/shared/start_preferences.fsc
	$(COMPILE) --check src/session/start_preferences.fsc
	$(COMPILE) --check tests/start_preferences/run.fsc
	$(COMPILE) $< -o $@

.PHONY: start-preferences start-preferences-check
start-preferences-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/start_preferences.fsc
	$(COMPILE) --check src/session/start_preferences.fsc
	$(COMPILE) --check tests/start_preferences/run.fsc

start-preferences: build/lopix-session build/start-preferences-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-preferences-test
