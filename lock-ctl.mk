include Makefile

LC_INPUTS = src/session/lock_ctl.fsc src/session/lock_coordinator.fsc tests/lock_ctl/mock_locker.fsc tests/lock_ctl/run.fsc lock-ctl.mk $(SHARED_INPUTS)

.PHONY: lock-ctl-check lock-ctl-test
lock-ctl-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/lock_ctl.fsc
	$(COMPILE) --check tests/lock_ctl/mock_locker.fsc
	$(COMPILE) --check tests/lock_ctl/run.fsc

build/mock-locker: tests/lock_ctl/mock_locker.fsc $(LC_INPUTS) | build
	$(COMPILE) $< -o $@

build/lock-ctl-test: tests/lock_ctl/run.fsc $(LC_INPUTS) | build
	$(COMPILE) $< -o $@

lock-ctl-test: lock-ctl-check build/mock-locker build/lock-ctl-test
	$(PRIVATE) timeout 120 /build/lock-ctl-test
