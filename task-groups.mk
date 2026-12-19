include Makefile

.PHONY: task-groups-test
task-groups-test: task-groups-pure build/task-groups-live build/lopix-wm
	$(PRIVATE) timeout 35 dbus-run-session -- /build/task-groups-live

.PHONY: task-groups-pure
task-groups-pure: build/task-groups
	$(PRIVATE) timeout 25 /build/task-groups

build/task-groups: tests/task_groups/pure.fsc src/shared/task_groups.fsc task-groups.mk | build
	$(COMPILE) $< -o $@
build/task-groups-live: tests/task_groups/live.fsc src/shared/task_groups.fsc task-groups.mk \
                       $(wildcard tests/integration/*.fsc) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
