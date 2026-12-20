include Makefile

PANEL_SCENES := panels-graphite-100-plain panels-silver-125-cm panels-silver-100-plain panels-graphite-125-cm
.PHONY: settings-panel-sources $(PANEL_SCENES)
settings-panel-sources: $(PANEL_SCENES)

$(PANEL_SCENES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(PANEL_SCENES): build/panel-sources build/lopix-session build/lopix-shell build/lopix-wm
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/panel-sources $(subst -, ,$(patsubst panels-%,%,$@))

build/panel-sources: tests/settings_panel_sources/run.fsc $(wildcard tests/settings_panel_sources/*.fsc tests/integration/*.fsc src/settings/*.fsc src/settings/modules/*.fsc) tests/response/close.fsc tests/workflows/driver.fsc settings-panel-sources.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
