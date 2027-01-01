include Makefile

LFC_INPUTS = src/session/lifecycle_ctl.fsc src/session/lifecycle_check.fsc src/session/session_lifecycle.fsc src/session/lock_ctl.fsc src/session/lock_coordinator.fsc src/shared/power_inhibitors.fsc src/shared/power_actions.fsc tests/lifecycle_ctl/run.fsc tests/power_inhibitors/fixture.fsc tests/lock_ctl/mock_locker.fsc mk/suites/session/lifecycle-ctl.mk $(SHARED_INPUTS)

.PHONY: lifecycle-ctl-check lifecycle-ctl-test
lifecycle-ctl-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/power_actions.fsc
	$(COMPILE) -I tests --check src/session/lifecycle_ctl.fsc
	$(COMPILE) -I tests --check tests/lifecycle_ctl/run.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
	$(COMPILE) -I tests --check tests/lock_ctl/mock_locker.fsc

$(call test-program,lifecycle-inhibitors-fixture,power_inhibitors/fixture,$(LFC_INPUTS))

build/lifecycle-mock-locker: tests/lock_ctl/mock_locker.fsc $(LFC_INPUTS) | build
	$(COMPILE) $< -o $@

$(call test-program,lifecycle-ctl-test,lifecycle_ctl/run,$(LFC_INPUTS))

lifecycle-ctl-test: build/power-bus.conf lifecycle-ctl-check build/lifecycle-inhibitors-fixture build/lifecycle-mock-locker build/lifecycle-ctl-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/lifecycle-ctl-test
