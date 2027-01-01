include Makefile

POWER_INHIBITORS_INPUTS = src/shared/power_inhibitors.fsc tests/power_inhibitors/fixture.fsc tests/power_inhibitors/run.fsc mk/suites/session/power-inhibitors.mk $(SHARED_INPUTS)

$(call test-program,power-inhibitors-fixture,power_inhibitors/fixture,$(POWER_INHIBITORS_INPUTS))
$(call test-program,power-inhibitors-run,power_inhibitors/run,$(POWER_INHIBITORS_INPUTS))

.PHONY: power-inhibitors-check power-inhibitors-test
power-inhibitors-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/power_inhibitors.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/run.fsc
power-inhibitors-test: build/power-bus.conf power-inhibitors-check build/power-inhibitors-fixture build/power-inhibitors-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/power-inhibitors-run
