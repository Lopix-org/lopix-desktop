include Makefile

SESSION_LIFECYCLE_INPUTS = src/session/session_lifecycle.fsc tests/session_lifecycle/run.fsc tests/power_inhibitors/fixture.fsc session-lifecycle.mk $(SHARED_INPUTS)

build/session-lifecycle-fixture: tests/power_inhibitors/fixture.fsc $(SESSION_LIFECYCLE_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/session-lifecycle-run: tests/session_lifecycle/run.fsc $(SESSION_LIFECYCLE_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: session-lifecycle-check session-lifecycle-test
session-lifecycle-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/session_lifecycle.fsc
	$(COMPILE) -I tests --check tests/session_lifecycle/run.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
session-lifecycle-test: session-lifecycle-check build/session-lifecycle-fixture build/session-lifecycle-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/session-lifecycle-run
