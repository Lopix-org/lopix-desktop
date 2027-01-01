include Makefile

POWER_STAGE = build/power-daemon-stage
.PHONY: power-daemon-check power-daemon-test
power-daemon-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/power_daemon.fsc
	$(COMPILE) -I tests --check tests/power_daemon/run.fsc
	$(COMPILE) -I tests --check tests/power_daemon/locker.fsc

build/power-daemon-inhibitors: tests/power_inhibitors/fixture.fsc $(POWER_DAEMON_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

# powerd starts the lock screen beside it. Here that is a stand-in.
$(POWER_STAGE):
	mkdir -p $@

$(POWER_STAGE)/lopix-powerd: build/lopix-powerd | $(POWER_STAGE)
	cp $< $@

$(POWER_STAGE)/lopix-locker: tests/power_daemon/locker.fsc src/shared/lock_mark.fsc power-daemon.mk $(LIB_INPUTS) | $(POWER_STAGE)
	$(COMPILE) $< -o $@

build/power-daemon-battery: tests/battery/mock.fsc power-daemon.mk $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/power-daemon-modes: tests/power_profiles/fixture.fsc power-daemon.mk $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/power-daemon-test: tests/power_daemon/run.fsc $(POWER_DAEMON_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

power-daemon-test: power-daemon-check build/lopix-powerd $(POWER_STAGE)/lopix-powerd $(POWER_STAGE)/lopix-locker build/power-bus.conf build/power-daemon-inhibitors build/power-daemon-battery build/power-daemon-modes build/power-daemon-test
	$(PRIVATE) timeout 90 dbus-run-session -- /build/power-daemon-test
