include Makefile

.PHONY: task-picker-controls task-picker-baseline task-picker-test
.PHONY: task-picker-controls-plain task-picker-controls-composite
.PHONY: task-picker-baseline-plain task-picker-baseline-composite

task-picker-controls: task-picker-controls-plain task-picker-controls-composite
task-picker-baseline: task-picker-baseline-plain task-picker-baseline-composite
task-picker-test: task-picker-controls task-picker-baseline

PICKER_TESTS = task-picker-controls-plain task-picker-controls-composite \
               task-picker-baseline-plain task-picker-baseline-composite

$(PICKER_TESTS): PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/$@" /gallery
task-picker-controls-composite task-picker-baseline-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite

$(PICKER_TESTS): build/task-picker-live build/lopix-shell build/lopix-wm build/lopix-session | build
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-picker-live $(if $(filter task-picker-controls-%,$@),controls,preview) $(if $(filter %-composite,$@),composite,plain)

build/task-picker-live: tests/task_picker/cards.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/task/task-picker.mk | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
