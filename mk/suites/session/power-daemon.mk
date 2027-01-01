include Makefile

POWER_STAGE = build/power-daemon-stage
.PHONY: power-daemon-check power-daemon-test
power-daemon-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/power_daemon.fsc
	$(COMPILE) -I tests --check tests/power_daemon/run.fsc
	$(COMPILE) -I tests --check tests/power_daemon/locker.fsc

$(call test-program,power-daemon-inhibitors,power_inhibitors/fixture,$(POWER_DAEMON_INPUTS))

# powerd starts the lock screen beside it. Here that is a stand-in.
$(POWER_STAGE):
	mkdir -p $@

$(POWER_STAGE)/lopix-powerd: build/lopix-powerd | $(POWER_STAGE)
	cp $< $@

$(POWER_STAGE)/lopix-locker: tests/power_daemon/locker.fsc src/shared/lock_mark.fsc mk/suites/session/power-daemon.mk $(LIB_INPUTS) | $(POWER_STAGE)
	$(COMPILE) $< -o $@

$(call test-program,power-daemon-battery,battery/mock,mk/suites/session/power-daemon.mk)

$(call test-program,power-daemon-modes,power_profiles/fixture,mk/suites/session/power-daemon.mk)

$(call test-program,power-daemon-test,power_daemon/run,$(POWER_DAEMON_INPUTS))

power-daemon-test: power-daemon-check build/lopix-powerd $(POWER_STAGE)/lopix-powerd $(POWER_STAGE)/lopix-locker build/power-bus.conf build/power-daemon-inhibitors build/power-daemon-battery build/power-daemon-modes build/power-daemon-test
	$(PRIVATE) timeout 90 dbus-run-session -- /build/power-daemon-test
