include Makefile

PREVIEW_INPUTS = src/shared/window_capture.fsc src/shell/task_preview.fsc src/shell/task_preview_x11.fsc src/shell/task_preview_paint.fsc
FILTER_INPUTS = src/shell/task_filter.fsc src/shared/task_groups.fsc src/shared/workareas.fsc src/shared/workspaces.fsc

.PHONY: task-preview task-preview-pure task-preview-plain task-preview-composite
task-preview: task-preview-pure task-preview-plain task-preview-composite

task-preview-pure: build/task-preview-pure | build
	$(PRIVATE) timeout 30 /build/task-preview-pure

build/task-preview-pure: tests/task_preview/pure.fsc $(PREVIEW_INPUTS) $(FILTER_INPUTS) $(LIB_INPUTS) task-preview.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

# Each live mode gets its own private display, HOME, TMPDIR and capture
# directory. The prebuilt compositor is read-only and only the composite
# mode starts it.
task-preview-plain task-preview-composite: PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite
task-preview-plain: build/task-preview-live | build
	mkdir -p build/task-preview-plain
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-preview-live plain

task-preview-composite: build/task-preview-live | build
	mkdir -p build/task-preview-composite
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-preview-live composite

build/task-preview-live: tests/task_preview/live.fsc $(wildcard tests/integration/*.fsc) $(PREVIEW_INPUTS) $(FILTER_INPUTS) $(LIB_INPUTS) task-preview.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
