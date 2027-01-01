include Makefile

.PHONY: appearance-portal-check appearance-portal-test
appearance-portal-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/appearance_portal.fsc
	$(COMPILE) --check tests/appearance_portal/run.fsc

appearance-portal-test: appearance-portal-check build/appearance-portal-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/appearance-portal-test

build/appearance-portal-test: tests/appearance_portal/run.fsc src/shared/appearance_portal.fsc $(SHARED_INPUTS) mk/suites/services/appearance-portal.mk | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@
