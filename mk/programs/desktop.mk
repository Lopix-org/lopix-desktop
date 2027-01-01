WM := $(wildcard src/wm/*.fsc)
WM_INPUTS := src/main.fsc $(WM) $(SHARED_INPUTS) mk/programs/desktop.mk
NOTIFICATION_INPUTS := src/notifications/main.fsc $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) mk/programs/desktop.mk
WEATHER_INPUTS := src/weather/main.fsc $(wildcard src/weather/*.fsc) VERSION $(SHARED_INPUTS) mk/programs/desktop.mk
FINDER_INPUTS := src/finder/main.fsc $(wildcard src/finder/*.fsc) src/session/background.fsc $(SHARED_INPUTS) mk/programs/desktop.mk

build/lopix-wm: $(WM_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-notifications: $(NOTIFICATION_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-weather: $(WEATHER_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-finder: $(FINDER_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-dns: src/dns/main.fsc $(wildcard src/dns/*.fsc) src/session/background.fsc $(SHARED_INPUTS) mk/programs/desktop.mk | build
	$(COMPILE) $< -o $@
