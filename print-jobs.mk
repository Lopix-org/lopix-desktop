include Makefile

PJ_INPUTS = src/shared/print_jobs.fsc tests/print_jobs/fixture.fsc tests/print_jobs/run.fsc print-jobs.mk $(SHARED_INPUTS)

.PHONY: print-jobs-check print-jobs-test
print-jobs-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/print_jobs.fsc
	$(COMPILE) --check tests/print_jobs/fixture.fsc
	$(COMPILE) --check tests/print_jobs/run.fsc

build/print-jobs-fixture: tests/print_jobs/fixture.fsc $(PJ_INPUTS) | build
	$(COMPILE) $< -o $@

build/print-jobs-test: tests/print_jobs/run.fsc $(PJ_INPUTS) | build
	$(COMPILE) $< -o $@

print-jobs-test: print-jobs-check build/print-jobs-fixture build/print-jobs-test
	$(PRIVATE) timeout 30 /build/print-jobs-test
