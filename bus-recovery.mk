include Makefile

BUS_RECOVERY_INPUTS = $(wildcard tests/bus_recovery/*.fsc tests/bus_hold/*.fsc src/shell/*.fsc) $(SHARED_INPUTS) bus-recovery.mk
BUS_RECOVERY_BINS = build/qn-fixture build/battery-mock build/power-profiles-fixture build/bluetooth-fixture build/bus-recovery-test

build/qn-fixture: tests/network/fixture.fsc $(BUS_RECOVERY_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/battery-mock: tests/battery/mock.fsc $(BUS_RECOVERY_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/power-profiles-fixture: tests/power_profiles/fixture.fsc $(BUS_RECOVERY_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/bluetooth-fixture: tests/bluetooth/fixture.fsc $(BUS_RECOVERY_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/bus-recovery-test: tests/bus_recovery/run.fsc $(BUS_RECOVERY_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/history-panel: tests/bus_recovery/panel.fsc $(BUS_RECOVERY_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/history-recovery-test: tests/bus_recovery/history.fsc $(BUS_RECOVERY_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: bus-recovery-check bus-recovery-test history-recovery-test foreign-scan-test
bus-recovery-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/reopen.fsc
	$(COMPILE) -I tests --check tests/bus_recovery/run.fsc
	$(COMPILE) -I tests --check tests/bus_recovery/panel.fsc
	$(COMPILE) -I tests --check tests/bus_recovery/history.fsc
bus-recovery-test: bus-recovery-check $(BUS_RECOVERY_BINS)
	$(PRIVATE) timeout 120 /build/bus-recovery-test
history-recovery-test: bus-recovery-check build/history-panel build/history-recovery-test
	$(PRIVATE) timeout 60 /build/history-recovery-test
foreign-scan-test: bus-recovery-check $(BUS_RECOVERY_BINS)
	$(PRIVATE) timeout 60 /build/bus-recovery-test scan
