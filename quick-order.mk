include Makefile

build/quick-order-fixture: tests/quick_order/fixture.fsc $(SHARED_INPUTS) quick-order.mk | build
	$(COMPILE) --check tests/quick_order/fixture.fsc
	$(COMPILE) tests/quick_order/fixture.fsc -o $@

build/quick-order-run: tests/quick_order/run.fsc src/shell/quick_order.fsc $(SHARED_INPUTS) quick-order.mk | build
	$(COMPILE) --check src/shell/quick_order.fsc
	$(COMPILE) --check tests/quick_order/fixture.fsc
	$(COMPILE) -I tests --check tests/quick_order/run.fsc
	$(COMPILE) -I tests tests/quick_order/run.fsc -o $@

.PHONY: quick-order-check quick-order-test
quick-order-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/quick_order.fsc
	$(COMPILE) --check tests/quick_order/fixture.fsc
	$(COMPILE) -I tests --check tests/quick_order/run.fsc

quick-order-test: quick-order-check build/lopix-session build/quick-order-run build/quick-order-fixture
	$(PRIVATE) timeout 60 dbus-run-session -- /build/quick-order-run
