include Makefile

TASK_STRIP_OPTIONS_SRC = src/shell/task_strip_options.fsc
TASK_STRIP_OPTIONS_INPUTS = $(TASK_STRIP_OPTIONS_SRC) \
                            src/shell/task_strip_edit.fsc src/shell/task_strip_edit_view.fsc \
                            src/shell/edit.fsc src/shell/widget_edit.fsc src/shell/access.fsc \
                            $(SHARED_INPUTS) task-strip-options.mk

build/task-strip-options-test: tests/task_strip_options/run.fsc $(wildcard tests/integration/*.fsc) task-strip-options.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

.PHONY: task-strip-options-check task-strip-options-test task-strip-options

task-strip-options-check: $(LIB_INPUTS)
	$(COMPILE) --check $(TASK_STRIP_OPTIONS_SRC)
	$(COMPILE) --check src/shell/main.fsc
	$(COMPILE) -I tests --check tests/task_strip_options/run.fsc

task-strip-options-test: task-strip-options-check build/task-strip-options-test build/lopix-shell build/lopix-session build/lopix-wm
	mkdir -p build/task-strip-options
	$(PRIVATE) timeout 120 dbus-run-session -- /build/task-strip-options-test

task-strip-options-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-strip-options" /gallery

task-strip-options: task-strip-options-check task-strip-options-test
