include Makefile

.PHONY: quick-audio-check quick-audio-test
quick-audio-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/quick_audio/run.fsc
	$(COMPILE) --check src/shell/quick_audio.fsc
	$(COMPILE) --check src/shared/audio.fsc

build/qa-audio-fixture: tests/audio/fixture.fsc quick-audio.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/qa-mpris-fixture: tests/mpris/fixture.fsc quick-audio.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/quick-audio-test: tests/quick_audio/run.fsc src/shell/quick_audio.fsc src/shared/audio.fsc src/shared/mpris.fsc src/shell/quick_view.fsc $(SHARED_INPUTS) quick-audio.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

quick-audio-test: quick-audio-check build/qa-audio-fixture build/qa-mpris-fixture build/quick-audio-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/quick-audio-test
