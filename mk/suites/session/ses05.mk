include Makefile

SES05_INPUTS = $(wildcard src/session/*.fsc) tests/ses05/run.fsc tests/ses05/polkit_helper.fsc mk/suites/session/ses05.mk $(SHARED_INPUTS)

.PHONY: ses05-check ses05-test
ses05-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/locker.fsc
	$(COMPILE) --check src/session/polkit_agent.fsc
	$(COMPILE) --check src/session/lock_ctl.fsc
	$(COMPILE) -I tests --check tests/ses05/run.fsc

$(call test-program,ses05-test,ses05/run,$(SES05_INPUTS))

build/ses05-polkit-helper: tests/ses05/polkit_helper.fsc mk/suites/session/ses05.mk | build
	$(COMPILE) $< -o $@

ses05-test: ses05-check build/lopix-locker build/lopix-polkit-agent build/ses05-test build/ses05-polkit-helper
	$(PRIVATE) timeout 60 dbus-run-session -- /build/ses05-test
