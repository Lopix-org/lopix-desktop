include Makefile

COLD := cold-plan-graphite-100-plain cold-plan-graphite-100-cm
OWNER := cold-plan-owner-graphite-100-plain cold-plan-owner-graphite-100-cm
.PHONY: settings-cold-plan $(COLD) $(OWNER)
settings-cold-plan: $(OWNER) $(COLD)

build/cold-plan-test: tests/settings_cold_plan/run.fsc tests/settings_body/reader.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc $(SHARED_INPUTS) settings-cold-plan.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

$(COLD) $(OWNER): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
$(filter %cm,$(COLD) $(OWNER)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(COLD): build/cold-plan-test build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/cold-plan-test $(subst -, ,$(patsubst cold-plan-%,%,$@))
$(OWNER): build/cold-plan-test build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/cold-plan-test $(subst -, ,$(patsubst cold-plan-owner-%,%,$@)) owner
