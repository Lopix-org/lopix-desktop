include live-session.mk

.PHONY: new-windows-check new-windows-plain new-windows-composite new-windows-screens new-windows-test new-windows-live
new-windows-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/new_windows/run.fsc
	$(COMPILE) -I tests --check tests/new_windows/live.fsc

build/new-windows-test: tests/new_windows/run.fsc $(wildcard tests/integration/*.fsc) new-windows.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

new-windows-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
new-windows-plain new-windows-composite: new-windows-check build/new-windows-test build/lopix-wm
	$(PRIVATE) timeout 90 dbus-run-session -- /build/new-windows-test

# Two monitors. SCREENS=dragon opens the real Dragon Player.
build/new-windows-screens: tests/new_windows/two_screens.fsc $(wildcard tests/integration/*.fsc) new-windows.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
new-windows-screens: build/new-windows-screens build/lopix-wm
	$(PRIVATE) timeout 60 dbus-run-session -- /build/new-windows-screens $(SCREENS)

new-windows-test: new-windows-plain new-windows-composite new-windows-screens

# Pictures of ten programs in the staged desktop. LIVE_EDGE is the panel edge
# from layout.conf: 1 bottom, 2 top, 3 left, 4 right.
LIVE_EDGE ?= 1
build/new-windows-live: tests/new_windows/live.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc) new-windows.mk $(SHARED_INPUTS) $(LIVE_STAMP) | build
	$(COMPILE) -I tests $< -o $@
new-windows-live: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/build/live-captures" /captures --setenv LIVE_SCALE $(LIVE_SCALE) --setenv LIVE_LIGHT $(LIVE_LIGHT) --setenv LIVE_EDGE $(LIVE_EDGE)
new-windows-live: new-windows-check $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-settings $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-logind build/new-windows-live | $(LIVE_CAPTURES)
	$(PRIVATE) timeout 90 dbus-run-session -- /build/new-windows-live
