include Makefile

.PHONY: network-check network-test
network-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/network/run.fsc
	$(COMPILE) -I tests --check tests/network/fixture.fsc

$(call test-program,network-fixture,network/fixture,mk/suites/services/network.mk)
build/network-test: tests/network/run.fsc mk/suites/services/network.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

network-test: network-check build/network-fixture build/network-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/network-test
