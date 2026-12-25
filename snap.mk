include live-session.mk

.PHONY: snap snap-plain snap-composite
snap: snap-plain snap-composite
snap-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
snap-plain snap-composite: build/snap-test build/lopix-wm
	$(PRIVATE) timeout 40 dbus-run-session -- /build/snap-test $@

build/snap-test: tests/snap/run.fsc tests/snap/beside.fsc $(wildcard tests/integration/*.fsc) snap.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

# Real drags in the staged desktop, with a picture of every offer in
# build/live-captures. LIVE_EDGE is the panel edge from layout.conf:
# 1 bottom, 2 top, 3 left, 4 right.
.PHONY: snap-live
LIVE_EDGE ?= 1
build/snap-live: tests/snap/live.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc) snap.mk $(SHARED_INPUTS) $(LIVE_STAMP) | build
	$(COMPILE) -I tests $< -o $@
snap-live: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/build/live-captures" /captures --setenv LIVE_SCALE $(LIVE_SCALE) --setenv LIVE_LIGHT $(LIVE_LIGHT) --setenv LIVE_EDGE $(LIVE_EDGE)
snap-live: $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-settings $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-logind build/snap-live | $(LIVE_CAPTURES)
	$(PRIVATE) timeout 90 dbus-run-session -- /build/snap-live
