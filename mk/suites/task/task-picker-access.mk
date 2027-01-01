include Makefile

TASK_PICKER_ACCESS_INPUTS = src/shell/task_picker_access.fsc \
	$(wildcard src/shell/*.fsc) $(SHARED_INPUTS) mk/suites/task/task-picker-access.mk

$(call test-program,task-picker-access-host,task_picker_access/host,$(wildcard tests/task_picker_access/*.fsc) $(TASK_PICKER_ACCESS_INPUTS))

$(call test-program,task-picker-access-observer,task_picker_access/observer,$(wildcard tests/task_picker_access/*.fsc) $(wildcard tests/integration/*.fsc))

$(call test-program,task-picker-access-test,task_picker_access/run,$(wildcard tests/task_picker_access/*.fsc) $(wildcard tests/integration/*.fsc))

TASK_PICKER_ACCESS_BINS = build/task-picker-access-host build/task-picker-access-observer \
	build/task-picker-access-test

.PHONY: task-picker-access task-picker-access-check task-picker-access-plain \
	task-picker-access-composite
task-picker-access-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/task_picker_access.fsc
	$(COMPILE) --check src/shell/task_picker.fsc
	$(COMPILE) --check src/shell/task_picker_x11.fsc
	$(COMPILE) -I tests --check tests/task_picker_access/host.fsc
	$(COMPILE) -I tests --check tests/task_picker_access/observer.fsc
	$(COMPILE) -I tests --check tests/task_picker_access/run.fsc

task-picker-access-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-picker-access" /gallery
task-picker-access-plain: $(TASK_PICKER_ACCESS_BINS)
	mkdir -p build/task-picker-access
	$(PRIVATE) timeout 240 dbus-run-session -- /build/task-picker-access-test plain

task-picker-access-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-picker-access" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
task-picker-access-composite: $(TASK_PICKER_ACCESS_BINS)
	mkdir -p build/task-picker-access
	$(PRIVATE) timeout 240 dbus-run-session -- /build/task-picker-access-test composite

task-picker-access: task-picker-access-check task-picker-access-plain task-picker-access-composite
