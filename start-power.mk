include Makefile

SP_INPUTS = src/shell/start_power.fsc src/shell/power_state.fsc src/session/lifecycle_ctl.fsc src/session/lifecycle_check.fsc src/session/session_lifecycle.fsc src/session/lock_ctl.fsc src/session/lock_coordinator.fsc src/shared/power_inhibitors.fsc src/shared/power_actions.fsc tests/start_power/run.fsc tests/power_inhibitors/fixture.fsc tests/lock_ctl/mock_locker.fsc start-power.mk $(SHARED_INPUTS)

.PHONY: start-power-check start-power-test
start-power-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/power_actions.fsc
	$(COMPILE) -I tests --check src/shell/start_power.fsc
	$(COMPILE) -I tests --check tests/start_power/run.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
	$(COMPILE) -I tests --check tests/lock_ctl/mock_locker.fsc
	! grep -q mock src/shell/start_power.fsc src/session/lock_ctl.fsc src/session/lifecycle_ctl.fsc
	$(SHELL_COMPILE) src/shell/main.fsc -o build/lopix-shell-check
	! strings build/lopix-shell-check | grep -q mock-bin

build/power-bus.conf: tests/power_inhibitors/bus.conf | build
	cp $< $@

build/sp-inhibitors-fixture: tests/power_inhibitors/fixture.fsc $(SP_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/sp-stage:
	mkdir -p $@

build/sp-stage/lopix-locker: tests/lock_ctl/mock_locker.fsc $(SP_INPUTS) | build/sp-stage
	$(COMPILE) $< -o $@

build/sp-stage/start-power-test: tests/start_power/run.fsc $(SP_INPUTS) | build/sp-stage
	$(COMPILE) -I tests $< -o $@

# The suite hides and restores its locker, so each run works on its own copy
# in the sandbox. A shared folder would let parallel runs move each other's.
start-power-test: build/power-bus.conf
start-power-test: start-power-check build/sp-inhibitors-fixture build/sp-stage/lopix-locker build/sp-stage/start-power-test
	$(PRIVATE) timeout 60 dbus-run-session -- sh -c "cp -r /build/sp-stage /tmp/sp-stage && exec /tmp/sp-stage/start-power-test"
