include Makefile

BLUETOOTH_INPUTS = src/shared/bluetooth.fsc tests/bluetooth/fixture.fsc tests/bluetooth/run.fsc bluetooth.mk $(SHARED_INPUTS)

build/bluetooth-fixture: tests/bluetooth/fixture.fsc $(BLUETOOTH_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/bluetooth-run: tests/bluetooth/run.fsc $(BLUETOOTH_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: bluetooth-check bluetooth-test
bluetooth-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/bluetooth.fsc
	$(COMPILE) -I tests --check tests/bluetooth/fixture.fsc
	$(COMPILE) -I tests --check tests/bluetooth/run.fsc
bluetooth-test: bluetooth-check build/bluetooth-fixture build/bluetooth-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/bluetooth-run
