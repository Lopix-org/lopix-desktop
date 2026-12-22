include Makefile

POWER_IDLE_INPUTS = src/session/power_idle.fsc tests/power_idle/run.fsc tests/power_inhibitors/fixture.fsc power-idle.mk $(SHARED_INPUTS)

build/power-idle-fixture: tests/power_inhibitors/fixture.fsc $(POWER_IDLE_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/power-idle-run: tests/power_idle/run.fsc $(POWER_IDLE_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: power-idle-check power-idle-test
power-idle-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/power_idle.fsc
	$(COMPILE) -I tests --check tests/power_idle/run.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
power-idle-test: power-idle-check build/power-idle-fixture build/power-idle-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/power-idle-run
