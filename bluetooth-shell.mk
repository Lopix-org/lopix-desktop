include Makefile

.PHONY: bluetooth-shell-check bluetooth-shell-test
bluetooth-shell-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shell/bluetooth_ctl.fsc
	$(COMPILE) -I tests --check tests/bluetooth_shell/mock_audio.fsc
	$(COMPILE) -I tests --check tests/bluetooth_shell/run.fsc

build/bt-shell-fixture: tests/bluetooth/fixture.fsc bluetooth-shell.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/bt-audio-mock: tests/bluetooth_shell/mock_audio.fsc bluetooth-shell.mk | build
	$(COMPILE) $< -o $@
build/bt-shell-test: tests/bluetooth_shell/run.fsc src/shell/bluetooth_ctl.fsc src/shared/bluetooth.fsc src/shared/audio.fsc $(SHARED_INPUTS) bluetooth-shell.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

bluetooth-shell-test: bluetooth-shell-check build/bt-shell-fixture build/bt-audio-mock build/bt-shell-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/bt-shell-test
