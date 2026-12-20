include settings-candidate.mk

THEME_EDITOR ?= build/lopix-settings-candidate
FIT_CASES := parity-loss-100 parity-graphite-100 parity-silver-100 parity-graphite-150 parity-silver-150 parity-graphite-75 parity-silver-400
PARITY_CASES := parity-style parity-expiry parity-live $(FIT_CASES)
.PHONY: settings-theme-parity $(PARITY_CASES)
settings-theme-parity: $(PARITY_CASES)

$(PARITY_CASES): PRIVATE_EXTRA = \
    $(if $(filter-out build/lopix-settings,$(THEME_EDITOR)),--ro-bind "$(abspath $(THEME_EDITOR))" /build/lopix-settings) \
    --bind "$(CURDIR)/build/$@" /gallery
$(PARITY_CASES): build/lopix-settings $(THEME_EDITOR) build/lopix-session
parity-style parity-expiry: build/parity-style-test
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/parity-style-test $(if $(filter parity-expiry,$@),expiry)
parity-live: all build/parity-live-test
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/parity-live-test

PARITY_INPUTS := $(wildcard tests/settings_theme_parity/*.fsc tests/integration/xlib.fsc src/session/*.fsc src/settings/*.fsc) $(SHARED_INPUTS) settings-theme-parity.mk
build/parity-style-test: PROFILE = -I tests --overlay tests/style_editor/profile.fsc tests/settings_theme_parity/style.fsc
build/parity-live-test: PROFILE = -I tests/shortcuts -I tests --overlay tests/theme_session/profile.fsc tests/settings_theme_parity/live.fsc
build/parity-style-test: tests/style_editor/run.fsc tests/style_editor/profile.fsc
build/parity-live-test: tests/theme_session/run.fsc tests/theme_session/profile.fsc tests/shortcuts/product.fsc tests/shortcuts/editor_test.fsc
build/parity-style-test build/parity-live-test: $(PARITY_INPUTS) | build
	$(COMPILE) $(PROFILE) --check $(filter %/run.fsc,$^)
	$(COMPILE) $(PROFILE) $(filter %/run.fsc,$^) -o $@

$(FIT_CASES): build/parity-style-test
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/parity-style-test $(subst -, ,$(patsubst parity-%,%,$@))

parity-silver-100: build/parity-translated
build/parity-translated: tests/settings_theme_parity/translated.fsc $(wildcard src/settings/modules/*.fsc) $(PARITY_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
