include Makefile

POWER_COORD_INPUTS = src/session/power_coordinator.fsc src/session/idle_source.fsc src/session/power_idle.fsc src/shared/idle_preferences.fsc src/shared/power_inhibitors.fsc src/shared/brightness.fsc src/shared/backlight.fsc tests/power_coordinator/run.fsc tests/power_inhibitors/fixture.fsc tests/backlight/mock.fsc tests/backlight/login.fsc tests/power_inhibitors/bus.conf power-coordinator.mk $(SHARED_INPUTS)

build/power-bus.conf: tests/power_inhibitors/bus.conf | build
	cp $< $@

build/power-coord-inhibitors: tests/power_inhibitors/fixture.fsc $(POWER_COORD_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/power-coord-backlight: tests/backlight/mock.fsc $(POWER_COORD_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/power-coord-run: tests/power_coordinator/run.fsc $(POWER_COORD_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: power-coordinator-check power-coordinator-test
power-coordinator-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/power_coordinator.fsc
	$(COMPILE) -I tests --check tests/power_coordinator/run.fsc
power-coordinator-test: power-coordinator-check build/power-bus.conf build/power-coord-inhibitors build/power-coord-backlight build/power-coord-run
	$(PRIVATE) timeout 120 dbus-run-session -- /build/power-coord-run
