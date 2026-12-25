include Makefile
# The rules alone are in quick: tests/task_groups/pure.fsc.

.PHONY: task-groups-test
task-groups-test: build/task-groups-live build/lopix-wm
	$(PRIVATE) timeout 35 dbus-run-session -- /build/task-groups-live

build/task-groups-live: tests/task_groups/live.fsc src/shared/task_groups.fsc task-groups.mk \
                       $(wildcard tests/integration/*.fsc) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
