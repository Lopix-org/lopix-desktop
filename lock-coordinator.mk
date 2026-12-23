include Makefile

LOCK_COORDINATOR_INPUTS = src/session/lock_coordinator.fsc tests/lock_coordinator/run.fsc lock-coordinator.mk $(SHARED_INPUTS)

build/lock-coordinator-run: tests/lock_coordinator/run.fsc $(LOCK_COORDINATOR_INPUTS) | build
	$(COMPILE) $< -o $@

.PHONY: lock-coordinator-check lock-coordinator-test
lock-coordinator-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/lock_coordinator.fsc
	$(COMPILE) --check tests/lock_coordinator/run.fsc

lock-coordinator-test: lock-coordinator-check build/lock-coordinator-run
	$(PRIVATE) timeout 30 /build/lock-coordinator-run
