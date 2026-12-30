include Makefile

POWER_DAEMON_INPUTS = src/session/bus_output.fsc $(wildcard src/session/game_*.fsc) src/session/power_hold.fsc src/shared/keep_awake.fsc src/shared/game_mark.fsc src/shared/power_off.fsc src/shared/power_preferences.fsc src/session/idle_lock.fsc src/session/power_switches.fsc src/session/power_settings.fsc src/session/power_daemon.fsc src/session/power_coordinator.fsc src/session/idle_source.fsc src/session/power_idle.fsc src/session/idle_settings.fsc src/session/idle_sleep.fsc src/session/sleep_hold.fsc src/shared/lock_mark.fsc src/session/idle_preferences.fsc src/session/notice.fsc src/session/lock_ctl.fsc src/session/lock_coordinator.fsc src/shared/idle_preferences.fsc src/shared/power_inhibitors.fsc src/shared/brightness.fsc src/shared/backlight.fsc src/session/autostart.fsc src/session/children.fsc power-daemon.mk $(SHARED_INPUTS)

POWER_STAGE = build/power-daemon-stage
.PHONY: power-daemon-check power-daemon-test
power-daemon-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/power_daemon.fsc
	$(COMPILE) -I tests --check tests/power_daemon/run.fsc
	$(COMPILE) -I tests --check tests/power_daemon/locker.fsc

build/lopix-powerd: src/session/power_daemon.fsc src/session/background.fsc $(POWER_DAEMON_INPUTS) | build
	$(COMPILE) $< -o $@

build/power-bus.conf: tests/power_inhibitors/bus.conf | build
	cp $< $@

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
