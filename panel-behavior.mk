include Makefile

build/panel-behavior-run: tests/panel_behavior/run.fsc src/shared/panel_behavior.fsc $(SHARED_INPUTS) panel-behavior.mk | build
	$(COMPILE) --check src/shared/panel_behavior.fsc
	$(COMPILE) --check tests/panel_behavior/run.fsc
	$(COMPILE) $< -o $@

.PHONY: panel-behavior-check panel-behavior-test
panel-behavior-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/panel_behavior.fsc
	$(COMPILE) --check tests/panel_behavior/run.fsc

panel-behavior-test: panel-behavior-check build/panel-behavior-run
	$(PRIVATE) timeout 30 /build/panel-behavior-run
