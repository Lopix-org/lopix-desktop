include mk/suites/integration/ux-review.mk

.PHONY: task-buttons-check task-buttons-test
$(call test-program,task-buttons-test,task_buttons/run,tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) mk/suites/task/task-buttons.mk)

task-buttons-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/task_buttons/run.fsc

# The whole desktop on two displays, as in ux-review.mk.
task-buttons-test: private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/task-buttons" /out --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" $(SOUND_LIBRARY)
task-buttons-test: $(UX_DESKTOP) build/task-buttons-test
	mkdir -p build/task-buttons
	$(PRIVATE) timeout 240 dbus-run-session -- bash -c 'DBUS_SYSTEM_BUS_ADDRESS="$$DBUS_SESSION_BUS_ADDRESS" exec /build/task-buttons-test'
