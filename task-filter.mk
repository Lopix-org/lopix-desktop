include Makefile

.PHONY: task-filter-test task-filter-pure task-filter-live
task-filter-test: task-filter-pure task-filter-live

task-filter-pure: build/task-filter
	$(PRIVATE) timeout 30 /build/task-filter

build/task-filter: tests/task_filter/pure.fsc src/shell/task_filter.fsc \
                   src/shared/task_groups.fsc src/shared/workareas.fsc \
                   src/shared/workspaces.fsc task-filter.mk | build
	$(COMPILE) $< -o $@

task-filter-live: build/task-filter-live build/lopix-wm
	$(PRIVATE) timeout 35 dbus-run-session -- /build/task-filter-live

build/task-filter-live: tests/task_filter/live.fsc src/shell/task_filter.fsc \
                        src/shared/task_groups.fsc src/shared/workareas.fsc \
                        src/shared/workspaces.fsc $(wildcard tests/integration/*.fsc) \
                        $(LIB_INPUTS) task-filter.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
