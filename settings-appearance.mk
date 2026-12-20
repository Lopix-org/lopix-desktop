include Makefile

.PHONY: settings-appearance
APPEARANCE_SCENES ?= graphite-48-100-opaque graphite-48-125-cm graphite-36-100-cm graphite-36-125-opaque \
               silver-48-100-cm silver-48-125-opaque silver-36-100-opaque silver-36-125-cm \
               graphite-48-100-cm graphite-48-125-opaque graphite-36-100-opaque graphite-36-125-cm \
               silver-48-100-opaque silver-48-125-cm silver-36-100-cm silver-36-125-opaque
APPEARANCE_TARGETS := $(addprefix appearance-,$(APPEARANCE_SCENES))
.PHONY: $(APPEARANCE_TARGETS)
settings-appearance: $(APPEARANCE_TARGETS)

$(APPEARANCE_TARGETS): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(APPEARANCE_TARGETS): build/appearance-client build/appearance-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 75 dbus-run-session -- /build/appearance-observer $(subst -, ,$(patsubst appearance-%,%,$@))

build/appearance-%: tests/settings_appearance/%.fsc $(wildcard tests/settings_appearance/*.fsc tests/settings_body/reader.fsc tests/arch_routes/* src/settings/modules/*.fsc tests/settings_access/*.fsc tests/integration/*.fsc tests/response/*.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-appearance.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
