include Makefile

build/panel-activation-run: tests/panel_activation/run.fsc src/shared/panel_activation.fsc $(SHARED_INPUTS) panel-activation.mk | build
	$(COMPILE) --check src/shared/panel_activation.fsc
	$(COMPILE) --check tests/panel_activation/run.fsc
	$(COMPILE) $< -o $@

.PHONY: panel-activation-check panel-activation-test
panel-activation-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/panel_activation.fsc
	$(COMPILE) --check tests/panel_activation/run.fsc

panel-activation-test: panel-activation-check build/panel-activation-run
	$(PRIVATE) timeout 30 /build/panel-activation-run
