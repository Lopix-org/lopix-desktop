include Makefile
include mk/suites/shell/shell.mk

# One program plays the lock screen, a program that answers and the started apps.
# The Shell looks for its siblings beside itself, so both sit in one folder.
SCH_STAGE = mkdir /tmp/stage && cp /build/lopix-shell /tmp/stage/ && \
	for n in lopix-locker lopix-settings app answer; do cp /build/shell-children-test /tmp/stage/$$n; done && \
	export DBUS_SYSTEM_BUS_ADDRESS="$$DBUS_SESSION_BUS_ADDRESS" &&

.PHONY: shell-children-check shell-children-test
# Waiting for any child takes the results of the others. Only the gate may
# collect children that nobody owns.
shell-children-check: $(LIB_INPUTS)
	! grep -rnE 'waitpid\(-1|wait4\(-1|waitid\(0' src/shell src/shared src/session/lock_ctl.fsc
	$(SHELL_COMPILE) -I tests --check tests/shell_children/run.fsc

build/shell-children-test: tests/shell_children/run.fsc src/session/lock_ctl.fsc src/session/lock_coordinator.fsc src/shell/platform.fsc mk/suites/shell/shell-children.mk $(SHARED_INPUTS) | build
	$(SHELL_COMPILE) -I tests $< -o $@

shell-children-test: shell-children-check build/lopix-shell build/lopix-wm build/shell-children-test
	$(PRIVATE) timeout 120 dbus-run-session -- sh -c '$(SCH_STAGE) exec /build/shell-children-test'
