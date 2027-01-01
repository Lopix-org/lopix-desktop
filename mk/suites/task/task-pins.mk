include Makefile

.PHONY: task-pins-check task-pins-test
build/task-pins-test: tests/task_pins/run.fsc $(SHELL_INPUTS) mk/suites/task/task-pins.mk | build
	$(SHELL_COMPILE) --check $<
	$(SHELL_COMPILE) $< -o $@

task-pins-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/task_pins.fsc
	$(COMPILE) --check src/session/task_pins.fsc
	$(SHELL_COMPILE) --check src/shell/task_pins.fsc
	$(SHELL_COMPILE) --check tests/task_pins/run.fsc

task-pins-test: task-pins-check build/task-pins-test build/lopix-session
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-pins-test
