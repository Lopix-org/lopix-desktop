include Makefile

.PHONY: window-capture window-capture-plain window-capture-composite
window-capture: window-capture-plain window-capture-composite
window-capture-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
window-capture-plain window-capture-composite: build/window-capture-test build/lopix-wm
	$(PRIVATE) timeout 60 dbus-run-session -- /build/window-capture-test $@

build/window-capture-test: tests/window_capture/run.fsc $(wildcard tests/integration/*.fsc) mk/suites/capture/window-capture.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
