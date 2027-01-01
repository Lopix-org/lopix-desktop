include Makefile
# The sound module against a private PipeWire without any real device.
.PHONY: sound-service-test
build/sound-service: tests/audio/service.fsc $(SHARED_INPUTS) mk/suites/services/sound-service.mk | build
	$(COMPILE) $< -o $@
sound-service-test: build/sound-service
	@$(PRIVATE) timeout 60 dbus-run-session -- /build/sound-service
