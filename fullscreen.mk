include Makefile

.PHONY: fullscreen fullscreen-plain fullscreen-composite
fullscreen: fullscreen-plain fullscreen-composite
fullscreen-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
fullscreen-plain fullscreen-composite: build/fullscreen-test build/lopix-wm
	$(PRIVATE) timeout 40 dbus-run-session -- /build/fullscreen-test $@

build/fullscreen-test: tests/fullscreen/run.fsc $(wildcard tests/integration/*.fsc) fullscreen.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
