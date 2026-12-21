include Makefile

build/quick-preferences-run: tests/quick_preferences/run.fsc src/shared/quick_preferences.fsc src/session/quick_preferences.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) quick-preferences.mk | build
	$(COMPILE) --check src/shared/quick_preferences.fsc
	$(COMPILE) --check src/session/quick_preferences.fsc
	$(COMPILE) --check tests/quick_preferences/run.fsc
	$(COMPILE) $< -o $@

.PHONY: quick-preferences-check quick-preferences-test
quick-preferences-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/quick_preferences.fsc
	$(COMPILE) --check src/session/quick_preferences.fsc
	$(COMPILE) --check tests/quick_preferences/run.fsc

quick-preferences-test: quick-preferences-check build/lopix-session build/quick-preferences-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/quick-preferences-run
