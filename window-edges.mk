include live-session.mk

.PHONY: window-edges-check window-edges-plain window-edges-composite window-edges-test window-edges-live
window-edges-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/window_edges/run.fsc

build/window-edges-test: tests/window_edges/run.fsc $(wildcard tests/integration/*.fsc) window-edges.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

window-edges-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
window-edges-plain window-edges-composite: window-edges-check build/window-edges-test build/lopix-wm
	$(PRIVATE) timeout 90 dbus-run-session -- /build/window-edges-test

window-edges-test: window-edges-plain window-edges-composite
