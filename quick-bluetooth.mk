include Makefile

QUICK_BT_DIR = tests/quick_bluetooth
QUICK_BT_INPUTS = $(wildcard $(QUICK_BT_DIR)/*.fsc) tests/bluetooth/fixture.fsc \
	tests/bluetooth/bus.conf quick-bluetooth.mk $(SHARED_INPUTS) $(wildcard tests/integration/*.fsc) \
	$(SHELL_INPUTS)

build/bluetooth-bus.conf: tests/bluetooth/bus.conf quick-bluetooth.mk | build
	cp $< $@

build/bluetooth-fixture: tests/bluetooth/fixture.fsc $(SHARED_INPUTS) quick-bluetooth.mk | build
	$(COMPILE) -I tests $< -o $@

build/quick-bluetooth-test: $(QUICK_BT_DIR)/run.fsc $(QUICK_BT_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

QUICK_BT_BINS = build/quick-bluetooth-test build/bluetooth-fixture build/bluetooth-bus.conf \
	build/lopix-shell build/lopix-wm build/lopix-session build/lopix-settings

.PHONY: quick-bluetooth-check quick-bluetooth-test quick-bluetooth

quick-bluetooth-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check $(QUICK_BT_DIR)/run.fsc
	$(COMPILE) -I tests --check tests/bluetooth/fixture.fsc
	$(COMPILE) --check src/shell/quick_bluetooth.fsc
	$(COMPILE) --check src/shell/bluetooth_agent.fsc
	$(COMPILE) --check src/shell/quick_bluetooth_panel.fsc

quick-bluetooth-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-bluetooth-captures" /gallery
quick-bluetooth-test: quick-bluetooth-check $(QUICK_BT_BINS)
	mkdir -p build/quick-bluetooth-captures
	$(PRIVATE) timeout 240 dbus-run-session -- /build/quick-bluetooth-test functional
	$(PRIVATE) timeout 240 dbus-run-session -- /build/quick-bluetooth-test adapters
	$(PRIVATE) timeout 300 dbus-run-session -- /build/quick-bluetooth-test captures

quick-bluetooth: quick-bluetooth-test
