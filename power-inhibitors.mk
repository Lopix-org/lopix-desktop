include Makefile

POWER_INHIBITORS_INPUTS = src/shared/power_inhibitors.fsc tests/power_inhibitors/fixture.fsc tests/power_inhibitors/run.fsc power-inhibitors.mk $(SHARED_INPUTS)

build/power-bus.conf: tests/power_inhibitors/bus.conf | build
	cp $< $@

build/power-inhibitors-fixture: tests/power_inhibitors/fixture.fsc $(POWER_INHIBITORS_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/power-inhibitors-run: tests/power_inhibitors/run.fsc $(POWER_INHIBITORS_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: power-inhibitors-check power-inhibitors-test
power-inhibitors-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/power_inhibitors.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/run.fsc
power-inhibitors-test: build/power-bus.conf power-inhibitors-check build/power-inhibitors-fixture build/power-inhibitors-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/power-inhibitors-run
