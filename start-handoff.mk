include Makefile

build/start-handoff: tests/start_handoff/run.fsc tests/start_input/grab.fsc tests/integration/xlib.fsc tests/integration/process.fsc $(SHARED_INPUTS) start-handoff.mk | build
	$(COMPILE) -I tests $< -o $@

HANDOFF = start-handoff start-handoff-hung-key start-handoff-hung-click start-handoff-hung-menu
.PHONY: start-handoff-all $(HANDOFF)
start-handoff-all: $(HANDOFF)
$(HANDOFF): build/start-handoff
	$(PRIVATE) timeout 20 dbus-run-session -- /build/start-handoff $@
