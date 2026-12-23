include Makefile

.PHONY: portal-client-check portal-client-test
portal-client-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/portal_client.fsc
	$(COMPILE) -I tests --check tests/portal_client/run.fsc
	$(COMPILE) -I tests --check tests/portal_client/fixture.fsc

build/portal-fixture: tests/portal_client/fixture.fsc portal-client.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/portal-client-test: tests/portal_client/run.fsc portal-client.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

portal-client-test: portal-client-check build/portal-fixture build/portal-client-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/portal-client-test
