include Makefile

QA05_INPUTS = tests/qa05/run.fsc mk/suites/integration/qa05.mk \
	src/shell/quick_network.fsc src/shared/network.fsc \
	src/shell/quick_audio.fsc src/shared/audio.fsc src/shared/mpris.fsc \
	src/shell/removable_media_ctl.fsc src/shared/removable_media.fsc \
	src/session/lifecycle_ctl.fsc src/session/lifecycle_check.fsc src/session/session_lifecycle.fsc \
	src/session/lock_ctl.fsc src/session/lock_coordinator.fsc \
	src/shared/power_inhibitors.fsc \
	$(wildcard src/notifications/*.fsc) \
	$(SHARED_INPUTS)

.PHONY: qa05-check qa05-test
qa05-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/qa05/run.fsc
	$(COMPILE) --check src/notifications/main.fsc

$(call test-program,qa05-qn-fixture,network/fixture,mk/suites/integration/qa05.mk)

build/qa05-sound.so: tests/audio/stand_in.fsc mk/suites/integration/qa05.mk $(SHARED_INPUTS) | build
	$(COMPILE) --shared $< -o $@

$(call test-program,qa05-rm-fixture,removable_media/fixture,mk/suites/integration/qa05.mk)

$(call test-program,qa05-inhibitors-fixture,power_inhibitors/fixture,mk/suites/integration/qa05.mk)

build/qa05-mock-locker: tests/lock_ctl/mock_locker.fsc mk/suites/integration/qa05.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

build/qa05-notifications: src/notifications/main.fsc $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/suites/integration/qa05.mk | build
	$(COMPILE) $< -o $@

$(call test-program,qa05-run,qa05/run,$(QA05_INPUTS))

qa05-test: build/power-bus.conf qa05-check build/qa05-qn-fixture build/qa05-sound.so build/qa05-rm-fixture build/qa05-inhibitors-fixture build/qa05-mock-locker build/qa05-notifications build/qa05-run
	$(PRIVATE) timeout 90 dbus-run-session -- /build/qa05-run
