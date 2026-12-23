include Makefile

SES05_INPUTS = src/session/locker.fsc src/session/polkit_agent.fsc src/session/lock_ctl.fsc src/session/lock_coordinator.fsc tests/ses05/run.fsc ses05.mk $(SHARED_INPUTS)

.PHONY: ses05-check ses05-test
ses05-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/locker.fsc
	$(COMPILE) --check src/session/polkit_agent.fsc
	$(COMPILE) --check src/session/lock_ctl.fsc
	$(COMPILE) -I tests --check tests/ses05/run.fsc

.PHONY: ses05-real-locker
ses05-real-locker:
	mkdir -p build
	$(COMPILE) src/session/locker.fsc -o build/lopix-locker

build/lopix-polkit-agent: src/session/polkit_agent.fsc $(SES05_INPUTS) | build
	$(COMPILE) $< -o $@

build/ses05-test: tests/ses05/run.fsc $(SES05_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

ses05-test: ses05-check ses05-real-locker build/lopix-polkit-agent build/ses05-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/ses05-test
