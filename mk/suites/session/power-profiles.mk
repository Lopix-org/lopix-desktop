include Makefile

.PHONY: power-profiles-check power-profiles
power-profiles-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/power_profiles/run.fsc
	$(COMPILE) -I tests --check tests/power_profiles/fixture.fsc

build/power-profiles-test: tests/power_profiles/run.fsc mk/suites/session/power-profiles.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

power-profiles: power-profiles-check build/power-profiles-fixture build/power-profiles-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/power-profiles-test
