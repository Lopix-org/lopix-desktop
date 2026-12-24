include Makefile

QUICK_BT_DIR = tests/quick_bluetooth
QUICK_BT_INPUTS = $(wildcard $(QUICK_BT_DIR)/*.fsc) tests/bluetooth/fixture.fsc \
	tests/ux/hardware.fsc quick-bluetooth.mk $(SHARED_INPUTS) $(wildcard tests/integration/*.fsc) \
	$(SHELL_INPUTS)

build/bluetooth-fixture: tests/bluetooth/fixture.fsc $(SHARED_INPUTS) quick-bluetooth.mk | build
	$(COMPILE) -I tests $< -o $@

build/quick-bluetooth-test: $(QUICK_BT_DIR)/run.fsc $(QUICK_BT_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

QUICK_BT_BINS = build/quick-bluetooth-test build/bluetooth-fixture

.PHONY: quick-bluetooth-check quick-bluetooth-test quick-bluetooth

quick-bluetooth-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check $(QUICK_BT_DIR)/run.fsc
	$(COMPILE) -I tests --check tests/bluetooth/fixture.fsc
	$(COMPILE) --check src/shell/quick_bluetooth.fsc
	$(COMPILE) --check src/shell/bluetooth_agent.fsc
	$(COMPILE) --check src/shell/status_bluetooth.fsc

quick-bluetooth-test: quick-bluetooth-check $(QUICK_BT_BINS)
	$(PRIVATE) timeout 60 dbus-run-session -- /build/quick-bluetooth-test

quick-bluetooth: quick-bluetooth-test
