include mk/suites/settings/settings-candidate.mk

NARROW_INPUTS := $(wildcard tests/settings_narrow/*.fsc tests/settings_flows/*.fsc tests/arch_routes/*.fsc \
    tests/integration/*.fsc tests/response/*.fsc tests/settings_decision/reader.fsc tests/settings_frame_access/reader.fsc \
    tests/workflows/driver.fsc tests/shortcuts/product.fsc src/session/*.fsc)
build/narrow-observer: tests/settings_narrow/run.fsc $(NARROW_INPUTS) $(SHARED_INPUTS) mk/suites/settings/settings-narrow.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

NARROW_SCENES := narrow-graphite-311-plain narrow-graphite-319-cm narrow-graphite-320-plain narrow-graphite-324-cm narrow-silver-320-cm
.PHONY: settings-narrow $(NARROW_SCENES)
settings-narrow: $(NARROW_SCENES)
$(NARROW_SCENES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(NARROW_SCENES): build/lopix-settings-candidate build/narrow-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/narrow-observer $(subst -, ,$(patsubst narrow-%,%,$@))
