include Makefile

RB_INPUTS = src/shared/real_backends.fsc src/shared/audio.fsc src/shared/input_preferences.fsc src/settings/input_controller.fsc src/session/power_daemon.fsc tests/real_backends/run.fsc tests/real_backends/pw_meta_fixture.fsc tests/real_backends/dbus_mock.fsc real-backends.mk $(SHARED_INPUTS)

.PHONY: real-backends-check real-backends-test
real-backends-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/real_backends.fsc
	$(COMPILE) --check src/settings/input_controller.fsc
	$(COMPILE) --check src/session/power_daemon.fsc
	$(COMPILE) -I tests --check tests/real_backends/pw_meta_fixture.fsc
	$(COMPILE) -I tests --check tests/real_backends/dbus_mock.fsc
	$(COMPILE) -I tests --check tests/real_backends/run.fsc

build/pw-meta-fixture: tests/real_backends/pw_meta_fixture.fsc real-backends.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/sys07-dbus-mock: tests/real_backends/dbus_mock.fsc real-backends.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/real-backends-test: tests/real_backends/run.fsc $(RB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/lopix-powerd: src/session/power_daemon.fsc $(RB_INPUTS) | build
	$(COMPILE) $< -o $@

real-backends-test: real-backends-check build/pw-meta-fixture build/sys07-dbus-mock build/real-backends-test build/lopix-powerd
	$(PRIVATE) timeout 45 dbus-run-session -- /build/real-backends-test