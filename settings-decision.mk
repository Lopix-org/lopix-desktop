include Makefile

.PHONY: settings-decision
settings-decision: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/settings-decision" /gallery
settings-decision: build/decision-lease build/decision-client build/decision-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/settings-decision
	@$(foreach mode,opaque composite,$(foreach scene,graphite silver,$(foreach scale,100 125,$(foreach density,standard compact,$(PRIVATE) timeout 60 dbus-run-session -- /build/decision-observer $(mode) $(scene) $(scale) $(density) /gallery/$(mode)-$(scene)-$(scale)-$(density)- && )))) true
	$(PRIVATE) timeout 60 dbus-run-session -- /build/decision-observer opaque graphite 100 standard /gallery/lease- expiry
	$(PRIVATE) timeout 60 dbus-run-session -- /build/decision-observer opaque silver 100 standard /gallery/late- success
	$(PRIVATE) timeout 60 dbus-run-session -- /build/decision-observer composite graphite 125 compact /gallery/late- failure

build/decision-%: tests/settings_decision/%.fsc $(wildcard tests/settings_decision/*.fsc tests/arch_routes/*.fsc tests/workflows/*.fsc tests/integration/*.fsc tests/response/*.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-decision.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
