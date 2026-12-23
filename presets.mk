include Makefile

PR_INPUTS = src/settings/presets.fsc src/settings/profile_ctl.fsc src/shared/profile_bundle.fsc tests/presets/run.fsc presets.mk $(SHARED_INPUTS)

.PHONY: presets-check presets-test
presets-check: $(LIB_INPUTS)
	$(COMPILE) --check src/settings/presets.fsc
	$(COMPILE) -I tests --check tests/presets/run.fsc

build/presets-test: tests/presets/run.fsc $(PR_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

presets-test: presets-check build/presets-test
	$(PRIVATE) timeout 30 /build/presets-test