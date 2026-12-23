include Makefile

PBC_INPUTS = src/shell/panel_behavior_ctl.fsc src/shared/panel_behavior.fsc tests/panel_behavior_ctl/run.fsc panel-behavior-ctl.mk $(SHARED_INPUTS)

.PHONY: panel-behavior-ctl-check panel-behavior-ctl-test
panel-behavior-ctl-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/panel_behavior_ctl.fsc
	$(COMPILE) --check tests/panel_behavior_ctl/run.fsc

build/panel-behavior-ctl-test: tests/panel_behavior_ctl/run.fsc $(PBC_INPUTS) | build
	$(COMPILE) $< -o $@

panel-behavior-ctl-test: panel-behavior-ctl-check build/panel-behavior-ctl-test
	$(PRIVATE) timeout 40 /build/panel-behavior-ctl-test
