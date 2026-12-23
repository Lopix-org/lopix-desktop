include Makefile

POWER_DAEMON_INPUTS = src/session/power_daemon.fsc src/session/power_coordinator.fsc src/session/idle_source.fsc src/session/power_idle.fsc src/shared/idle_preferences.fsc src/shared/power_inhibitors.fsc src/shared/brightness.fsc src/shared/backlight.fsc src/session/autostart.fsc src/session/children.fsc power-daemon.mk $(SHARED_INPUTS)

.PHONY: power-daemon-check power-daemon-test
power-daemon-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/power_daemon.fsc
	$(COMPILE) -I tests --check tests/power_daemon/run.fsc

build/lopix-powerd: src/session/power_daemon.fsc $(POWER_DAEMON_INPUTS) | build
	$(COMPILE) $< -o $@

build/power-bus.conf: tests/power_inhibitors/bus.conf | build
	cp $< $@

build/power-daemon-inhibitors: tests/power_inhibitors/fixture.fsc $(POWER_DAEMON_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/power-daemon-test: tests/power_daemon/run.fsc $(POWER_DAEMON_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

power-daemon-test: power-daemon-check build/lopix-powerd build/power-bus.conf build/power-daemon-inhibitors build/power-daemon-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/power-daemon-test
