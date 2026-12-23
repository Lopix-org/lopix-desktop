include Makefile

SP_INPUTS = src/shell/start_power.fsc src/session/lifecycle_ctl.fsc src/session/session_lifecycle.fsc src/session/lock_ctl.fsc src/session/lock_coordinator.fsc src/shared/power_inhibitors.fsc tests/start_power/run.fsc tests/power_inhibitors/fixture.fsc tests/lock_ctl/mock_locker.fsc start-power.mk $(SHARED_INPUTS)

.PHONY: start-power-check start-power-test
start-power-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shell/start_power.fsc
	$(COMPILE) -I tests --check tests/start_power/run.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
	$(COMPILE) -I tests --check tests/lock_ctl/mock_locker.fsc

build/sp-inhibitors-fixture: tests/power_inhibitors/fixture.fsc $(SP_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/mock-bin/lopix-locker: tests/lock_ctl/mock_locker.fsc $(SP_INPUTS) | build/mock-bin
	$(COMPILE) $< -o $@

build/mock-bin:
	mkdir -p $@

build/start-power-test: tests/start_power/run.fsc $(SP_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

start-power-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build" /build
start-power-test: start-power-check build/sp-inhibitors-fixture build/mock-bin/lopix-locker build/start-power-test
	rm -f build/lopix-locker
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-power-test
