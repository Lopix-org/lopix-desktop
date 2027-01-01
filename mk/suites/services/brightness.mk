include mk/suites/services/backlight.mk

BRIGHTNESS_INPUTS = src/shared/brightness.fsc tests/brightness/client.fsc tests/brightness/run.fsc mk/suites/services/brightness.mk $(SHARED_INPUTS)

$(call test-program,brightness-client,brightness/client,$(BRIGHTNESS_INPUTS))
$(call test-program,brightness-run,brightness/run,$(BRIGHTNESS_INPUTS))

.PHONY: brightness-check brightness-test
brightness-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/brightness.fsc
	$(COMPILE) -I tests --check tests/brightness/client.fsc
	$(COMPILE) -I tests --check tests/brightness/run.fsc
brightness-test: brightness-check build/backlight-mock build/brightness-client build/brightness-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/brightness-run
