include Makefile

build/input-preferences-run: tests/input_preferences/run.fsc src/shared/input_preferences.fsc $(SHARED_INPUTS) input-preferences.mk | build
	$(COMPILE) --check src/shared/input_preferences.fsc
	$(COMPILE) --check tests/input_preferences/run.fsc
	$(COMPILE) $< -o $@

.PHONY: input-preferences-check input-preferences-test
input-preferences-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/input_preferences.fsc
	$(COMPILE) --check tests/input_preferences/run.fsc

input-preferences-test: input-preferences-check build/input-preferences-run
	$(PRIVATE) timeout 30 /build/input-preferences-run
