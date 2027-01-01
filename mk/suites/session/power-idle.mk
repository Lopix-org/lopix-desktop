include Makefile

POWER_IDLE_INPUTS = src/session/power_idle.fsc tests/power_idle/run.fsc tests/power_inhibitors/fixture.fsc mk/suites/session/power-idle.mk $(SHARED_INPUTS)

$(call test-program,power-idle-fixture,power_inhibitors/fixture,$(POWER_IDLE_INPUTS))
$(call test-program,power-idle-run,power_idle/run,$(POWER_IDLE_INPUTS))

.PHONY: power-idle-check power-idle-test
power-idle-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/power_idle.fsc
	$(COMPILE) -I tests --check tests/power_idle/run.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
power-idle-test: power-idle-check build/power-idle-fixture build/power-idle-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/power-idle-run
