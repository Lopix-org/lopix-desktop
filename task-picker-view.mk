include Makefile

PICKER_VIEW_SRC = src/shell/task_picker.fsc src/shell/task_picker_paint.fsc \
                  src/shell/task_picker_x11.fsc src/settings/popup_surface.fsc
PICKER_VIEW_PREVIEW = src/shared/window_capture.fsc src/shell/task_preview.fsc src/shell/task_preview_x11.fsc \
                      src/shell/task_preview_paint.fsc
PICKER_VIEW_FILTER = src/shell/task_filter.fsc src/shared/task_groups.fsc \
                     src/shared/workareas.fsc src/shared/workspaces.fsc
PICKER_VIEW_INPUTS = $(PICKER_VIEW_SRC) $(PICKER_VIEW_PREVIEW) $(PICKER_VIEW_FILTER)

.PHONY: task-picker-view-test task-picker-view-pure task-picker-view-plain task-picker-view-composite
task-picker-view-test: task-picker-view-pure task-picker-view-plain task-picker-view-composite

task-picker-view-pure: build/task-picker-view-pure | build
	$(PRIVATE) timeout 30 /build/task-picker-view-pure

build/task-picker-view-pure: tests/task_picker_view/pure.fsc $(PICKER_VIEW_SRC) \
                             $(PICKER_VIEW_FILTER) $(LIB_INPUTS) task-picker-view.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

task-picker-view-plain task-picker-view-composite: PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite

task-picker-view-plain: build/task-picker-view-live | build
	mkdir -p build/task-picker-view-plain
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-picker-view-live plain

task-picker-view-composite: build/task-picker-view-live | build
	mkdir -p build/task-picker-view-composite
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-picker-view-live composite

build/task-picker-view-live: tests/task_picker_view/live.fsc \
                             $(wildcard tests/integration/*.fsc) $(PICKER_VIEW_INPUTS) \
                             $(LIB_INPUTS) task-picker-view.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
