include Makefile

SESSION_LIFECYCLE_INPUTS = src/session/session_lifecycle.fsc tests/session_lifecycle/run.fsc tests/power_inhibitors/fixture.fsc mk/suites/session/session-lifecycle.mk $(SHARED_INPUTS)

$(call test-program,session-lifecycle-fixture,power_inhibitors/fixture,$(SESSION_LIFECYCLE_INPUTS))
$(call test-program,session-lifecycle-run,session_lifecycle/run,$(SESSION_LIFECYCLE_INPUTS))

.PHONY: session-lifecycle-check session-lifecycle-test
session-lifecycle-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/session_lifecycle.fsc
	$(COMPILE) -I tests --check tests/session_lifecycle/run.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
session-lifecycle-test: session-lifecycle-check build/session-lifecycle-fixture build/session-lifecycle-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/session-lifecycle-run
