include Makefile

QUICK_POWER_INPUTS = src/shell/quick_power.fsc \
	tests/quick_power/run.fsc \
	tests/battery/mock.fsc tests/power_profiles/fixture.fsc \
	mk/suites/shell/quick-power.mk $(SHARED_INPUTS)

build/quick-power-run: tests/quick_power/run.fsc $(QUICK_POWER_INPUTS) | build
	$(COMPILE) --check src/shell/quick_power.fsc
	$(COMPILE) -I tests --check tests/quick_power/run.fsc
	$(COMPILE) -I tests tests/quick_power/run.fsc -o $@

.PHONY: quick-power-check quick-power-test
quick-power-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/quick_power.fsc
	$(COMPILE) -I tests --check tests/battery/mock.fsc
	$(COMPILE) -I tests --check tests/power_profiles/fixture.fsc
	$(COMPILE) -I tests --check tests/quick_power/run.fsc

quick-power-test: quick-power-check build/battery-mock build/power-profiles-fixture build/quick-power-run
	$(PRIVATE) timeout 90 dbus-run-session -- /build/quick-power-run
