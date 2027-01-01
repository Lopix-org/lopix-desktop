include mk/suites/integration/live-session.mk

.PHONY: window-edges-check window-edges-plain window-edges-composite window-edges-test window-edges-live
window-edges-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/window_edges/run.fsc
	$(COMPILE) -I tests --check tests/window_edges/live.fsc

$(call test-program,window-edges-test,window_edges/run,$(wildcard tests/integration/*.fsc) mk/suites/wm/window-edges.mk)

window-edges-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
window-edges-plain window-edges-composite: window-edges-check build/window-edges-test build/lopix-wm
	$(PRIVATE) timeout 90 dbus-run-session -- /build/window-edges-test

window-edges-test: window-edges-plain window-edges-composite

# Pictures of the staged desktop. LIVE_EDGE is the panel edge from layout.conf:
# 1 bottom, 2 top, 3 left, 4 right.
LIVE_EDGE ?= 1
$(call test-program,window-edges-live,window_edges/live,$(wildcard tests/live/*.fsc tests/integration/*.fsc) mk/suites/wm/window-edges.mk $(LIVE_STAMP))
window-edges-live: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/build/live-captures" /captures --setenv LIVE_SCALE $(LIVE_SCALE) --setenv LIVE_LIGHT $(LIVE_LIGHT) --setenv LIVE_EDGE $(LIVE_EDGE)
window-edges-live: window-edges-check $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-settings $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-logind build/window-edges-live | $(LIVE_CAPTURES)
	$(PRIVATE) timeout 90 dbus-run-session -- /build/window-edges-live
