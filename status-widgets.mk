include Makefile

build/status-widgets-run: tests/status_widgets/run.fsc src/shared/status_widgets.fsc status-widgets.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check src/shared/status_widgets.fsc
	$(COMPILE) --check tests/status_widgets/run.fsc
	$(COMPILE) $< -o $@

.PHONY: status-widgets-check status-widgets-test
status-widgets-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/status_widgets.fsc
	$(COMPILE) --check tests/status_widgets/run.fsc

status-widgets-test: status-widgets-check build/status-widgets-run
	$(PRIVATE) timeout 30 /build/status-widgets-run
