include Makefile

build/window-rules-run: tests/window_rules/run.fsc src/shared/window_rules.fsc $(SHARED_INPUTS) window-rules.mk | build
	$(COMPILE) --check src/shared/window_rules.fsc
	$(COMPILE) --check tests/window_rules/run.fsc
	$(COMPILE) $< -o $@

.PHONY: window-rules-check window-rules-test
window-rules-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/window_rules.fsc
	$(COMPILE) --check tests/window_rules/run.fsc

window-rules-test: window-rules-check build/window-rules-run
	$(PRIVATE) timeout 30 /build/window-rules-run
