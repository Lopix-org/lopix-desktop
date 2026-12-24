include Makefile

RB_INPUTS = src/shared/real_backends.fsc src/session/idle_sleep.fsc src/session/sleep_hold.fsc src/session/idle_settings.fsc src/session/notice.fsc src/shared/audio.fsc src/shared/input_preferences.fsc src/settings/input_controller.fsc src/session/power_daemon.fsc tests/real_backends/run.fsc tests/real_backends/pw_meta_fixture.fsc tests/real_backends/dbus_mock.fsc real-backends.mk $(SHARED_INPUTS)

.PHONY: real-backends-check real-backends-test
real-backends-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/real_backends.fsc
	$(COMPILE) --check src/settings/input_controller.fsc
	$(COMPILE) --check src/session/power_daemon.fsc
	$(COMPILE) -I tests --check tests/real_backends/pw_meta_fixture.fsc
	$(COMPILE) -I tests --check tests/real_backends/dbus_mock.fsc
	$(COMPILE) -I tests --check tests/real_backends/run.fsc
	$(COMPILE) -I tests --check tests/real_backends/dpms.fsc

build/pw-meta-fixture: tests/real_backends/pw_meta_fixture.fsc real-backends.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/sys07-dbus-mock: tests/real_backends/dbus_mock.fsc real-backends.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/real-backends-test: tests/real_backends/run.fsc $(RB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/real-backends-dpms: tests/real_backends/dpms.fsc $(wildcard tests/integration/*.fsc) $(RB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/dpms-stand-in.so: tests/real_backends/dpms_stand_in.fsc real-backends.mk $(LIB_INPUTS) | build
	$(COMPILE) --shared $< -o $@

build/lopix-powerd: src/session/power_daemon.fsc $(RB_INPUTS) | build
	$(COMPILE) $< -o $@

real-backends-test: real-backends-check build/pw-meta-fixture build/sys07-dbus-mock build/real-backends-test build/real-backends-dpms build/dpms-stand-in.so build/lopix-powerd
	$(PRIVATE) timeout 45 dbus-run-session -- /build/real-backends-test
	$(PRIVATE) env LD_PRELOAD=/build/dpms-stand-in.so timeout 20 /build/real-backends-dpms
