include Makefile

BUS_RECOVERY_INPUTS = $(wildcard tests/bus_recovery/*.fsc tests/bus_hold/*.fsc src/shell/*.fsc) $(SHARED_INPUTS) mk/suites/services/bus-recovery.mk
BUS_RECOVERY_BINS = build/qn-fixture build/battery-mock build/power-profiles-fixture build/bluetooth-fixture build/bus-recovery-test

$(call test-program,bus-recovery-test,bus_recovery/run,$(BUS_RECOVERY_INPUTS))
$(call test-program,history-panel,bus_recovery/panel,$(BUS_RECOVERY_INPUTS))
$(call test-program,history-recovery-test,bus_recovery/history,$(BUS_RECOVERY_INPUTS))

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
