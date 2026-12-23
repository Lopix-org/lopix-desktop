include Makefile

build/wallpaper-prefs-run: tests/wallpaper_prefs/run.fsc src/shared/wallpaper_prefs.fsc $(SHARED_INPUTS) wallpaper-prefs.mk | build
	$(COMPILE) --check src/shared/wallpaper_prefs.fsc
	$(COMPILE) --check tests/wallpaper_prefs/run.fsc
	$(COMPILE) $< -o $@

.PHONY: wallpaper-prefs-check wallpaper-prefs-test
wallpaper-prefs-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/wallpaper_prefs.fsc
	$(COMPILE) --check tests/wallpaper_prefs/run.fsc

wallpaper-prefs-test: wallpaper-prefs-check build/wallpaper-prefs-run
	$(PRIVATE) timeout 30 /build/wallpaper-prefs-run
