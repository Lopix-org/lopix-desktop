include Makefile

.PHONY: quick-network-check quick-network-test
quick-network-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/quick_network/run.fsc
	$(COMPILE) --check src/shell/quick_network.fsc
	$(COMPILE) --check src/shared/network.fsc

build/qn-fixture: tests/network/fixture.fsc quick-network.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/quick-network-test: tests/quick_network/run.fsc src/shell/quick_network.fsc src/shared/network.fsc src/shell/quick_view.fsc $(SHARED_INPUTS) quick-network.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

quick-network-test: quick-network-check build/qn-fixture build/quick-network-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/quick-network-test
