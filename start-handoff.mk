include Makefile

build/start-handoff: tests/start_handoff/run.fsc $(wildcard tests/start_handoff/*.fsc) tests/integration/xlib.fsc tests/integration/process.fsc $(SHARED_INPUTS) start-handoff.mk | build
	$(COMPILE) -I tests $< -o $@

.PHONY: start-handoff start-handoff-composite start-handoff-queued
start-handoff-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
start-handoff start-handoff-composite start-handoff-queued: build/start-handoff
	$(PRIVATE) timeout 30 dbus-run-session -- /build/start-handoff $@
