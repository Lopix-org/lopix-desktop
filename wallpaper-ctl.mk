include Makefile

WPC_INPUTS = src/session/wallpaper_ctl.fsc src/shared/wallpaper_prefs.fsc tests/wallpaper_ctl/run.fsc wallpaper-ctl.mk $(SHARED_INPUTS)

.PHONY: wallpaper-ctl-check wallpaper-ctl-test
wallpaper-ctl-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/wallpaper_ctl.fsc
	$(COMPILE) --check tests/wallpaper_ctl/run.fsc

build/wallpaper-ctl-test: tests/wallpaper_ctl/run.fsc $(WPC_INPUTS) | build
	$(COMPILE) $< -o $@

wallpaper-ctl-test: wallpaper-ctl-check build/wallpaper-ctl-test
	$(PRIVATE) timeout 30 /build/wallpaper-ctl-test
