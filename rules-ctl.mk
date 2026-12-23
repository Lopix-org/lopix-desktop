include Makefile

RC_INPUTS = src/wm/rules_ctl.fsc src/shared/window_rules.fsc tests/rules_ctl/run.fsc rules-ctl.mk $(SHARED_INPUTS)

.PHONY: rules-ctl-check rules-ctl-test
rules-ctl-check: $(LIB_INPUTS)
	$(COMPILE) --check src/wm/rules_ctl.fsc
	$(COMPILE) --check tests/rules_ctl/run.fsc

build/rules-ctl-test: tests/rules_ctl/run.fsc $(RC_INPUTS) | build
	$(COMPILE) $< -o $@

rules-ctl-test: rules-ctl-check build/rules-ctl-test
	$(PRIVATE) timeout 30 /build/rules-ctl-test
