include ux-review.mk

.PHONY: task-buttons-check task-buttons-test
build/task-buttons-test: tests/task_buttons/run.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) src/session/xdnd.fsc $(SHARED_INPUTS) task-buttons.mk | build
	$(COMPILE) -I tests $< -o $@

task-buttons-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/task_buttons/run.fsc

# The whole desktop on two displays, as in ux-review.mk.
task-buttons-test: private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/task-buttons" /out --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/pw-dump --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/wpctl
task-buttons-test: $(UX_DESKTOP) build/task-buttons-test
	mkdir -p build/task-buttons
	$(PRIVATE) timeout 240 dbus-run-session -- bash -c 'DBUS_SYSTEM_BUS_ADDRESS="$$DBUS_SESSION_BUS_ADDRESS" exec /build/task-buttons-test'
