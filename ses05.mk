include Makefile

SES05_INPUTS = src/session/locker.fsc src/session/polkit_agent.fsc src/session/lock_ctl.fsc src/session/lock_coordinator.fsc tests/ses05/run.fsc tests/ses05/polkit_helper.fsc ses05.mk $(SHARED_INPUTS)

.PHONY: ses05-check ses05-test
ses05-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/locker.fsc
	$(COMPILE) --check src/session/polkit_agent.fsc
	$(COMPILE) --check src/session/lock_ctl.fsc
	$(COMPILE) -I tests --check tests/ses05/run.fsc

build/lopix-locker: src/session/locker.fsc $(SES05_INPUTS) | build
	$(COMPILE) $< -o $@

build/lopix-polkit-agent: src/session/polkit_agent.fsc $(SES05_INPUTS) | build
	$(COMPILE) $< -o $@

build/ses05-test: tests/ses05/run.fsc $(SES05_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/ses05-polkit-helper: tests/ses05/polkit_helper.fsc ses05.mk | build
	$(COMPILE) $< -o $@

ses05-test: ses05-check build/lopix-locker build/lopix-polkit-agent build/ses05-test build/ses05-polkit-helper
	$(PRIVATE) timeout 60 dbus-run-session -- /build/ses05-test
