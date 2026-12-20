include Makefile

.PHONY: settings-body
BODY_SCENES ?= graphite-48-100-opaque graphite-48-125-cm graphite-36-100-cm graphite-36-125-opaque \
               silver-48-100-cm silver-48-125-opaque silver-36-100-opaque silver-36-125-cm
BODY_TARGETS := $(addprefix body-,$(BODY_SCENES))
.PHONY: $(BODY_TARGETS)
settings-body: $(BODY_TARGETS)

$(BODY_TARGETS): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(BODY_TARGETS): build/body-client build/body-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 75 dbus-run-session -- /build/body-observer $(subst -, ,$(patsubst body-%,%,$@))

build/body-%: tests/settings_body/%.fsc $(wildcard tests/settings_body/*.fsc tests/arch_routes/* tests/settings_access/*.fsc tests/integration/*.fsc tests/response/*.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-body.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
