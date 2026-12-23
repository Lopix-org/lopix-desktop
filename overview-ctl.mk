include Makefile

OC_INPUTS = src/wm/overview_ctl.fsc src/shared/overview_plan.fsc tests/overview_ctl/run.fsc overview-ctl.mk $(SHARED_INPUTS)

.PHONY: overview-ctl-check overview-ctl-test
overview-ctl-check: $(LIB_INPUTS)
	$(COMPILE) --check src/wm/overview_ctl.fsc
	$(COMPILE) --check tests/overview_ctl/run.fsc

build/overview-ctl-test: tests/overview_ctl/run.fsc $(OC_INPUTS) | build
	$(COMPILE) $< -o $@

overview-ctl-test: overview-ctl-check build/overview-ctl-test
	$(PRIVATE) timeout 30 /build/overview-ctl-test
