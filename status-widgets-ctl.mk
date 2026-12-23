include Makefile

SWC_INPUTS = src/shell/status_widgets_ctl.fsc src/shared/status_widgets.fsc tests/status_widgets_ctl/run.fsc status-widgets-ctl.mk $(SHARED_INPUTS)

.PHONY: status-widgets-ctl-check status-widgets-ctl-test
status-widgets-ctl-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/status_widgets_ctl.fsc
	$(COMPILE) --check tests/status_widgets_ctl/run.fsc

build/status-widgets-ctl-test: tests/status_widgets_ctl/run.fsc $(SWC_INPUTS) | build
	$(COMPILE) $< -o $@

status-widgets-ctl-test: status-widgets-ctl-check build/status-widgets-ctl-test
	$(PRIVATE) timeout 30 /build/status-widgets-ctl-test
