include Makefile

DP_INPUTS = src/settings/modules/daily_pages.fsc src/shared/audio.fsc src/shared/effects.fsc src/shared/idle_preferences.fsc src/shared/bus.fsc tests/daily_pages/run.fsc daily-pages.mk $(SHARED_INPUTS)

.PHONY: daily-pages-check daily-pages-test
daily-pages-check: $(LIB_INPUTS)
	$(COMPILE) --check src/settings/modules/daily_pages.fsc
	$(COMPILE) -I tests --check tests/audio/fixture.fsc
	$(COMPILE) -I tests --check tests/daily_pages/run.fsc

build/audio-fixture: tests/audio/fixture.fsc daily-pages.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/daily-pages-test: tests/daily_pages/run.fsc $(DP_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

daily-pages-test: daily-pages-check build/audio-fixture build/daily-pages-test
	$(PRIVATE) timeout 30 /build/daily-pages-test