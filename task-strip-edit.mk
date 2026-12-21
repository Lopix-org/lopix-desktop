include Makefile

TASK_STRIP_EDIT_SRC = src/shell/task_strip_edit.fsc src/shell/task_strip_edit_view.fsc
TASK_STRIP_EDIT_INPUTS = $(TASK_STRIP_EDIT_SRC) $(SHARED_INPUTS) task-strip-edit.mk
TASK_STRIP_EDIT_TEST_INPUTS = $(wildcard tests/task_strip_edit/*.fsc) \
                              $(TASK_STRIP_EDIT_INPUTS) $(wildcard tests/integration/*.fsc)

.PHONY: task-strip-edit-check task-strip-edit-pure task-strip-edit-controller
.PHONY: task-strip-edit-host task-strip-edit-observer task-strip-edit-plain
.PHONY: task-strip-edit-composite task-strip-edit-test task-strip-edit

task-strip-edit-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/task_strip_edit.fsc
	$(COMPILE) --check src/shell/task_strip_edit_view.fsc
	$(COMPILE) -I tests --check tests/task_strip_edit/fixture.fsc
	$(COMPILE) -I tests --check tests/task_strip_edit/pure.fsc
	$(COMPILE) -I tests --check tests/task_strip_edit/controller.fsc
	$(COMPILE) -I tests --check tests/task_strip_edit/host.fsc
	$(COMPILE) -I tests --check tests/task_strip_edit/observer.fsc
	$(COMPILE) -I tests --check tests/task_strip_edit/run.fsc

build/task-strip-edit-pure: tests/task_strip_edit/pure.fsc $(TASK_STRIP_EDIT_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/task-strip-edit-fixture: tests/task_strip_edit/fixture.fsc $(TASK_STRIP_EDIT_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/task-strip-edit-controller: tests/task_strip_edit/controller.fsc \
                                  $(TASK_STRIP_EDIT_TEST_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/task-strip-edit-host: tests/task_strip_edit/host.fsc $(TASK_STRIP_EDIT_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/task-strip-edit-observer: tests/task_strip_edit/observer.fsc $(TASK_STRIP_EDIT_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/task-strip-edit-run: tests/task_strip_edit/run.fsc $(TASK_STRIP_EDIT_TEST_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

TASK_STRIP_EDIT_BINS = build/task-strip-edit-host build/task-strip-edit-observer \
                       build/task-strip-edit-run build/lopix-session

task-strip-edit-pure: build/task-strip-edit-pure | build
	$(PRIVATE) timeout 30 /build/task-strip-edit-pure

task-strip-edit-controller: build/task-strip-edit-controller \
                            build/task-strip-edit-fixture build/lopix-session | build
	$(PRIVATE) timeout 120 dbus-run-session -- /build/task-strip-edit-controller

task-strip-edit-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-strip-edit" /gallery
task-strip-edit-plain: $(TASK_STRIP_EDIT_BINS)
	mkdir -p build/task-strip-edit
	$(PRIVATE) timeout 240 dbus-run-session -- /build/task-strip-edit-run plain

task-strip-edit-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-strip-edit" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
task-strip-edit-composite: $(TASK_STRIP_EDIT_BINS)
	mkdir -p build/task-strip-edit
	$(PRIVATE) timeout 240 dbus-run-session -- /build/task-strip-edit-run composite

task-strip-edit-test: task-strip-edit-check task-strip-edit-pure task-strip-edit-controller \
                      task-strip-edit-plain task-strip-edit-composite

task-strip-edit: task-strip-edit-test
