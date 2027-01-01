include Makefile

BLUETOOTH_INPUTS = src/shared/bluetooth.fsc tests/bluetooth/fixture.fsc tests/bluetooth/run.fsc mk/suites/services/bluetooth.mk $(SHARED_INPUTS)

$(call test-program,bluetooth-run,bluetooth/run,$(BLUETOOTH_INPUTS))

.PHONY: bluetooth-check bluetooth-test
bluetooth-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/bluetooth.fsc
	$(COMPILE) -I tests --check tests/bluetooth/fixture.fsc
	$(COMPILE) -I tests --check tests/bluetooth/run.fsc
bluetooth-test: bluetooth-check build/bluetooth-fixture build/bluetooth-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/bluetooth-run
