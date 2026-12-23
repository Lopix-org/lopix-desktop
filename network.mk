include Makefile

.PHONY: network-check network-test
network-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/network/run.fsc
	$(COMPILE) -I tests --check tests/network/fixture.fsc

build/network-fixture: tests/network/fixture.fsc network.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/network-test: tests/network/run.fsc network.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

network-test: network-check build/network-fixture build/network-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/network-test
