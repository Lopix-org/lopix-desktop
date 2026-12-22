include backlight.mk

BRIGHTNESS_INPUTS = src/shared/brightness.fsc tests/brightness/client.fsc tests/brightness/run.fsc brightness.mk $(SHARED_INPUTS)

build/brightness-client: tests/brightness/client.fsc $(BRIGHTNESS_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/brightness-run: tests/brightness/run.fsc $(BRIGHTNESS_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: brightness-check brightness-test
brightness-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/brightness.fsc
	$(COMPILE) -I tests --check tests/brightness/client.fsc
	$(COMPILE) -I tests --check tests/brightness/run.fsc
brightness-test: brightness-check build/backlight-mock build/brightness-client build/brightness-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/brightness-run
