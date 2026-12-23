include Makefile

QA05_INPUTS = tests/qa05/run.fsc qa05.mk \
	src/shell/quick_network.fsc src/shared/network.fsc \
	src/shell/quick_audio.fsc src/shared/audio.fsc src/shared/mpris.fsc src/shell/quick_view.fsc \
	src/shell/bluetooth_ctl.fsc src/shared/bluetooth.fsc \
	src/shell/removable_media_ctl.fsc src/shared/removable_media.fsc \
	src/session/lifecycle_ctl.fsc src/session/session_lifecycle.fsc \
	src/session/lock_ctl.fsc src/session/lock_coordinator.fsc \
	src/shared/power_inhibitors.fsc \
	$(wildcard src/notifications/*.fsc) \
	$(SHARED_INPUTS)

.PHONY: qa05-check qa05-test
qa05-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/qa05/run.fsc
	$(COMPILE) --check src/notifications/main.fsc

build/qa05-qn-fixture: tests/network/fixture.fsc qa05.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/qa05-audio-fixture: tests/audio/fixture.fsc qa05.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/qa05-bt-fixture: tests/bluetooth/fixture.fsc qa05.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/qa05-rm-fixture: tests/removable_media/fixture.fsc qa05.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/power-bus.conf: tests/power_inhibitors/bus.conf | build
	cp $< $@

build/qa05-inhibitors-fixture: tests/power_inhibitors/fixture.fsc qa05.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/qa05-mock-locker: tests/lock_ctl/mock_locker.fsc qa05.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

build/qa05-notifications: src/notifications/main.fsc $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) qa05.mk | build
	$(COMPILE) $< -o $@

build/qa05-run: tests/qa05/run.fsc $(QA05_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

qa05-test: build/power-bus.conf qa05-check build/qa05-qn-fixture build/qa05-audio-fixture build/qa05-bt-fixture build/qa05-rm-fixture build/qa05-inhibitors-fixture build/qa05-mock-locker build/qa05-notifications build/qa05-run
	$(PRIVATE) timeout 90 dbus-run-session -- /build/qa05-run
