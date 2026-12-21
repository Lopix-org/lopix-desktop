include Makefile

# Focused mapped task-icon refresh coverage for the legacy Classic panel and a
# v5 Tasks instance. Uses a private archive and its own gallery directory.
TASK_ICON_REFRESH_INPUTS = tests/task_icon_refresh/run.fsc \
	$(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) \
	$(wildcard src/shell/*.fsc) task-icon-refresh.mk

build/task-icon-refresh-test: $(TASK_ICON_REFRESH_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

.PHONY: task-icon-refresh-check task-icon-refresh task-icon-refresh-legacy task-icon-refresh-v5
task-icon-refresh-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/main.fsc
	$(COMPILE) -I tests --check tests/task_icon_refresh/run.fsc

task-icon-refresh: task-icon-refresh-legacy task-icon-refresh-v5

task-icon-refresh-legacy: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-icon-refresh/legacy" /gallery
task-icon-refresh-legacy: build/task-icon-refresh-test build/lopix-shell build/lopix-wm | build
	mkdir -p build/task-icon-refresh/legacy
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-icon-refresh-test legacy

task-icon-refresh-v5: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-icon-refresh/v5" /gallery
task-icon-refresh-v5: build/task-icon-refresh-test build/lopix-shell build/lopix-wm | build
	mkdir -p build/task-icon-refresh/v5
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-icon-refresh-test v5
