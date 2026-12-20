include Makefile

build/start-handoff: tests/start_handoff/run.fsc $(wildcard tests/start_handoff/*.fsc) tests/integration/xlib.fsc tests/integration/process.fsc $(SHARED_INPUTS) start-handoff.mk | build
	$(COMPILE) -I tests $< -o $@

HANDOFF = start-handoff start-handoff-queued start-handoff-kill start-handoff-legacy
HANDOFF_COMPOSITE = $(addsuffix -composite,$(HANDOFF))
.PHONY: start-handoff-all $(HANDOFF) $(HANDOFF_COMPOSITE)
start-handoff-all: $(HANDOFF) $(HANDOFF_COMPOSITE)
$(HANDOFF_COMPOSITE): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(HANDOFF) $(HANDOFF_COMPOSITE): build/start-handoff
	$(PRIVATE) timeout 30 dbus-run-session -- /build/start-handoff $@
