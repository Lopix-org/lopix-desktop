include Makefile

build/screenshot-run: tests/screenshot/run.fsc src/shared/screenshot.fsc screenshot.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

.PHONY: screenshot-check screenshot-test
screenshot-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/screenshot.fsc
	$(COMPILE) --check tests/screenshot/run.fsc

screenshot-test: screenshot-check build/screenshot-run
	$(PRIVATE) timeout 30 /build/screenshot-run
