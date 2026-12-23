include Makefile

DLC_INPUTS = src/shell/desktop_ctl.fsc src/shared/desktop_layout.fsc tests/desktop_ctl/run.fsc desktop-ctl.mk $(SHARED_INPUTS)

.PHONY: desktop-ctl-check desktop-ctl-test
desktop-ctl-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/desktop_ctl.fsc
	$(COMPILE) --check tests/desktop_ctl/run.fsc

build/desktop-ctl-test: tests/desktop_ctl/run.fsc $(DLC_INPUTS) | build
	$(COMPILE) $< -o $@

desktop-ctl-test: desktop-ctl-check build/desktop-ctl-test
	$(PRIVATE) timeout 30 /build/desktop-ctl-test
