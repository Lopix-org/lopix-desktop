include live-session.mk

CUSTOM_INPUTS = tests/customization/run.fsc tests/customization/zones.fsc tests/customization/rule_probe.fsc tests/customization/cups_fixture.fsc customization-pages.mk $(SHARED_INPUTS)
CUSTOM_CAPTURES ?= build/custom-captures

.PHONY: customization-pages-check customization-pages customization-pages-test customization-pages-100 customization-pages-200 customization-pages-cups customization-pages-behavior customization-pages-timeout-decorations customization-pages-timeout-wallpaper
customization-pages-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/customization/run.fsc
	$(COMPILE) --check tests/customization/rule_probe.fsc
	$(COMPILE) --check tests/customization/cups_fixture.fsc

build/customization-rule-probe: tests/customization/rule_probe.fsc customization-pages.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

build/customization-cups-fixture: tests/customization/cups_fixture.fsc customization-pages.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

build/customization-run: tests/customization/run.fsc $(CUSTOM_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

$(CUSTOM_CAPTURES):
	mkdir -p $@

CUSTOM_STAGE_DEPS = customization-pages-check $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-settings $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-logind build/customization-run build/customization-rule-probe build/customization-cups-fixture $(CUSTOM_CAPTURES)

customization-pages-100: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/$(CUSTOM_CAPTURES)" /captures --setenv LIVE_WIDTH 1280 --setenv LIVE_HEIGHT 720 --setenv LIVE_SCALE 100 --setenv CUSTOM_CUPS 0
customization-pages-100: $(CUSTOM_STAGE_DEPS)
	$(PRIVATE) timeout 90 dbus-run-session -- /build/customization-run

customization-pages-200: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/$(CUSTOM_CAPTURES)" /captures --setenv LIVE_WIDTH 1280 --setenv LIVE_HEIGHT 720 --setenv LIVE_SCALE 200 --setenv CUSTOM_CUPS 0
customization-pages-200: $(CUSTOM_STAGE_DEPS)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/customization-run

customization-pages-cups: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/$(CUSTOM_CAPTURES)" /captures --tmpfs /usr/bin --ro-bind "$(CURDIR)/build/customization-cups-fixture" /usr/bin/lpstat --ro-bind "$(CURDIR)/build/customization-cups-fixture" /usr/bin/cancel --ro-bind /usr/bin/xmessage /usr/bin/xmessage --ro-bind /usr/bin/dbus-daemon /usr/bin/dbus-daemon --ro-bind /usr/bin/dbus-run-session /usr/bin/dbus-run-session --ro-bind /usr/bin/timeout /usr/bin/timeout --ro-bind /usr/bin/bash /usr/bin/bash --symlink bash /usr/bin/sh --ro-bind /usr/bin/env /usr/bin/env --setenv LIVE_WIDTH 1280 --setenv LIVE_HEIGHT 720 --setenv LIVE_SCALE 100 --setenv CUSTOM_CUPS 1
customization-pages-cups: $(CUSTOM_STAGE_DEPS)
	$(PRIVATE) timeout 90 dbus-run-session -- /build/customization-run

# Live effects, Cancel and closing, the image list, slides and rule positions.
customization-pages-behavior: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/$(CUSTOM_CAPTURES)" /captures --setenv LIVE_WIDTH 1280 --setenv LIVE_HEIGHT 720 --setenv LIVE_SCALE 100 --setenv CUSTOM_CUPS 0 --setenv CUSTOM_CASE behavior
customization-pages-behavior: $(CUSTOM_STAGE_DEPS)
	$(PRIVATE) timeout 150 dbus-run-session -- /build/customization-run

# Each waits for the real two minute lease.
customization-pages-timeout-decorations customization-pages-timeout-wallpaper: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/$(CUSTOM_CAPTURES)" /captures --setenv LIVE_WIDTH 1280 --setenv LIVE_HEIGHT 720 --setenv LIVE_SCALE 100 --setenv CUSTOM_CUPS 0 --setenv CUSTOM_CASE $(patsubst customization-pages-timeout-%,%,$@)
customization-pages-timeout-decorations customization-pages-timeout-wallpaper: $(CUSTOM_STAGE_DEPS)
	$(PRIVATE) timeout 180 dbus-run-session -- /build/customization-run

customization-pages: customization-pages-behavior customization-pages-timeout-decorations customization-pages-timeout-wallpaper customization-pages-100 customization-pages-200 customization-pages-cups

# The name the full feature run looks for.
customization-pages-test: customization-pages
