include Makefile

.PHONY: system-load-check system-load-test
system-load-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/system_load/run.fsc
build/system-load-run: tests/system_load/run.fsc system-load.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
system-load-test: system-load-check build/system-load-run
	$(PRIVATE) timeout 60 /build/system-load-run
