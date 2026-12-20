include Makefile

.PHONY: settings-samples
settings-samples: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/settings-samples" /gallery
settings-samples: build/sample-client build/sample-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/settings-samples
	@$(foreach mode,opaque composite,$(foreach scene,graphite silver mixed accessible,$(PRIVATE) timeout 60 dbus-run-session -- /build/sample-observer $(mode) $(scene) && )) true

build/sample-%: tests/settings_samples/%.fsc $(wildcard tests/settings_samples/*.fsc tests/response/*.fsc tests/arch_routes/state.fsc tests/integration/*.fsc src/settings/*.fsc src/settings/modules/sample*.fsc src/session/*.fsc themes/index/*.webp) $(SHARED_INPUTS) settings-samples.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
