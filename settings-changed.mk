include Makefile

.PHONY: settings-changed changed-check
changed-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/settings/changed.fsc

settings-changed: changed-check build/changed-model
	$(PRIVATE) dbus-run-session -- /build/changed-model

build/changed-%: tests/settings_changed/%.fsc $(wildcard tests/settings_changed/*.fsc tests/arch_routes/* tests/integration/*.fsc tests/response/*.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-changed.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

CHANGED_SCENES := changed-graphite-48-100-opaque changed-silver-36-125-cm
.PHONY: $(CHANGED_SCENES)
settings-changed: $(CHANGED_SCENES)
$(CHANGED_SCENES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(CHANGED_SCENES): build/changed-client build/changed-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 75 dbus-run-session -- /build/changed-observer $(subst -, ,$(patsubst changed-%,%,$@))
