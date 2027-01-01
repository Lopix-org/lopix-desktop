include Makefile

.PHONY: settings-pane
PANE_SCENES ?= graphite-48-100-opaque graphite-48-125-cm graphite-36-100-cm graphite-36-125-opaque \
               silver-48-100-cm silver-48-125-opaque silver-36-100-opaque silver-36-125-cm
PANE_TARGETS := $(addprefix pane-,$(PANE_SCENES))
.PHONY: $(PANE_TARGETS)
settings-pane: $(PANE_TARGETS)

$(PANE_TARGETS): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(PANE_TARGETS): build/pane-client build/pane-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 75 dbus-run-session -- /build/pane-observer $(subst -, ,$(patsubst pane-%,%,$@))

build/pane-%: tests/settings_pane/%.fsc $(wildcard tests/settings_pane/*.fsc tests/integration/*.fsc tests/response/*.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-pane.mk | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
