include Makefile

PG_INPUTS = tests/process_gate/run.fsc src/session/lock_ctl.fsc src/session/lock_coordinator.fsc src/shell/platform.fsc process-gate.mk $(SHARED_INPUTS)

.PHONY: process-gate-check process-gate-test
process-gate-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/process_gate/run.fsc

build/process-gate-test: $(PG_INPUTS) | build
	$(COMPILE) $< -o $@

process-gate-test: process-gate-check build/process-gate-test
	$(PRIVATE) timeout 120 /build/process-gate-test
