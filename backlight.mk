include Makefile

BACKLIGHT_INPUTS = src/shared/backlight.fsc tests/backlight/mock.fsc tests/backlight/login.fsc tests/backlight/client.fsc tests/backlight/run.fsc backlight.mk $(SHARED_INPUTS)

build/backlight-mock: tests/backlight/mock.fsc $(BACKLIGHT_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/backlight-client: tests/backlight/client.fsc $(BACKLIGHT_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/backlight-run: tests/backlight/run.fsc $(BACKLIGHT_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: backlight-check backlight-test
backlight-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/backlight.fsc
	$(COMPILE) -I tests --check tests/backlight/mock.fsc
	$(COMPILE) -I tests --check tests/backlight/client.fsc
	$(COMPILE) -I tests --check tests/backlight/run.fsc
backlight-test: backlight-check build/backlight-mock build/backlight-client build/backlight-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/backlight-run
