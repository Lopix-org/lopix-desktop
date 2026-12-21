include Makefile

.PHONY: task-source-test task-source-pure task-source-live task-source-check
task-source-test: task-source-pure task-source-live

task-source-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/task_source.fsc
	$(COMPILE) --check src/shell/task_source_x11.fsc
	$(COMPILE) -I tests --check tests/task_source/pure.fsc
	$(COMPILE) -I tests --check tests/task_source/live.fsc

task-source-pure: build/task-source-pure
	$(PRIVATE) timeout 30 /build/task-source-pure

build/task-source-pure: tests/task_source/pure.fsc src/shell/task_source.fsc \
                         src/shell/task_filter.fsc src/shared/task_groups.fsc \
                         src/shared/workareas.fsc src/shared/workspaces.fsc \
                         task-source.mk | build
	$(COMPILE) $< -o $@

task-source-live: build/task-source-live build/lopix-wm
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-source-live

build/task-source-live: tests/task_source/live.fsc src/shell/task_source.fsc \
                        src/shell/task_source_x11.fsc src/shell/tasks.fsc \
                        src/shell/spaces.fsc src/shell/task_filter.fsc \
                        src/shell/docks.fsc src/shell/catalog.fsc src/shell/platform.fsc \
                        $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) \
                        task-source.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
