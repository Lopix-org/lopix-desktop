include Makefile

.PHONY: network-ops-check network-ops-test
network-ops-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/network_ops.fsc
	$(COMPILE) -I tests --check tests/network_ops/fixture.fsc
	$(COMPILE) -I tests --check tests/network_ops/run.fsc

build/network-ops-bus.conf: tests/network_ops/bus.conf | build
	cp $< $@
build/network-ops-fixture: tests/network_ops/fixture.fsc network-ops.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/network-ops-test: tests/network_ops/run.fsc tests/integration/private_bus.fsc network-ops.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

network-ops-test: network-ops-check build/network-ops-bus.conf build/network-ops-fixture build/network-ops-test
	$(PRIVATE) timeout 90 /build/network-ops-test
