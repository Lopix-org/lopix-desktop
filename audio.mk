include Makefile

.PHONY: audio-check audio-test
audio-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/audio/run.fsc
	$(COMPILE) -I tests --check tests/audio/fixture.fsc
	$(COMPILE) --check src/shared/audio.fsc

build/audio-fixture: tests/audio/fixture.fsc audio.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/audio-test: tests/audio/run.fsc audio.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

# Private Bubblewrap: clearenv, tmpfs /tmp, no host audio env. The fixture
# is the only pw-dump/wpctl backend; host binaries are never invoked.
audio-test: audio-check build/audio-fixture build/audio-test
	$(PRIVATE) timeout 30 /build/audio-test
