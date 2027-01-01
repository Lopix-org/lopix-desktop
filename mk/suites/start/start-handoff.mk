include Makefile

$(call test-program,start-handoff,start_handoff/run,tests/start_input/grab.fsc tests/integration/xlib.fsc tests/integration/process.fsc mk/suites/start/start-handoff.mk)

HANDOFF = start-handoff start-handoff-hung-key start-handoff-hung-click start-handoff-hung-menu
.PHONY: start-handoff-all $(HANDOFF)
start-handoff-all: $(HANDOFF)
$(HANDOFF): build/start-handoff
	$(PRIVATE) timeout 20 dbus-run-session -- /build/start-handoff $@
