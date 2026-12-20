include settings-reopen.mk

build/held-probe: tests/settings_reopen_pin/held.fsc tests/settings_reopen/tree.fsc tests/settings_route_access/trace.fsc $(FLOW_INPUTS) settings-reopen-pin.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

.PHONY: reopen-held
reopen-held: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(CURDIR)/build/lopix-settings-candidate" /build/lopix-settings
reopen-held: all build/held-probe build/lopix-settings-candidate
	mkdir -p build/$@
	rm -f build/$@/bus.log
	$(PRIVATE) timeout 30 dbus-run-session -- /build/held-probe
