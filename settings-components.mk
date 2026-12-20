include Makefile

.PHONY: settings-components
COMPONENTS_SCENES ?= graphite-48-100-opaque graphite-48-125-cm graphite-36-100-cm graphite-36-125-opaque \
               silver-48-100-cm silver-48-125-opaque silver-36-100-opaque silver-36-125-cm \
               graphite-48-100-cm graphite-48-125-opaque graphite-36-100-opaque graphite-36-125-cm \
               silver-48-100-opaque silver-48-125-cm silver-36-100-cm silver-36-125-opaque
COMPONENTS_TARGETS := $(addprefix components-,$(COMPONENTS_SCENES))
.PHONY: $(COMPONENTS_TARGETS)
settings-components: $(COMPONENTS_TARGETS)

$(COMPONENTS_TARGETS): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(COMPONENTS_TARGETS): build/components-client build/components-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 75 dbus-run-session -- /build/components-observer $(subst -, ,$(patsubst components-%,%,$@))

build/components-%: tests/settings_components/%.fsc $(wildcard tests/settings_components/*.fsc tests/settings_body/reader.fsc tests/arch_routes/* src/settings/modules/*.fsc tests/settings_access/*.fsc tests/integration/*.fsc tests/response/*.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-components.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
