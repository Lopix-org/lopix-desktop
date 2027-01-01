include Makefile

.PHONY: network-ops-check network-ops-test
network-ops-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/network_ops.fsc
	$(COMPILE) -I tests --check tests/network_ops/fixture.fsc
	$(COMPILE) -I tests --check tests/network_ops/run.fsc

build/network-ops-bus.conf: tests/network_ops/bus.conf | build
	cp $< $@
$(call test-program,network-ops-fixture,network_ops/fixture,mk/suites/services/network-ops.mk)
$(call test-program,network-ops-test,network_ops/run,tests/integration/private_bus.fsc mk/suites/services/network-ops.mk)

network-ops-test: network-ops-check build/network-ops-bus.conf build/network-ops-fixture build/network-ops-test
	$(PRIVATE) timeout 90 /build/network-ops-test
