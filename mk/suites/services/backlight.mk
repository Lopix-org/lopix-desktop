include Makefile

BACKLIGHT_INPUTS = src/shared/backlight.fsc tests/backlight/mock.fsc tests/backlight/login.fsc tests/backlight/client.fsc tests/backlight/run.fsc mk/suites/services/backlight.mk $(SHARED_INPUTS)

$(call test-program,backlight-client,backlight/client,$(BACKLIGHT_INPUTS))
$(call test-program,backlight-run,backlight/run,$(BACKLIGHT_INPUTS))

.PHONY: backlight-check backlight-test
backlight-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/backlight.fsc
	$(COMPILE) -I tests --check tests/backlight/mock.fsc
	$(COMPILE) -I tests --check tests/backlight/client.fsc
	$(COMPILE) -I tests --check tests/backlight/run.fsc
backlight-test: backlight-check build/backlight-mock build/backlight-client build/backlight-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/backlight-run
