include settings-candidate.mk

DROPDOWN_SCENES := dropdown-graphite-100-cm dropdown-graphite-100-plain dropdown-silver-200-cm dropdown-silver-200-plain dropdown-graphite-narrow-cm dropdown-silver-narrow-plain
# The text field menu, More and the list: refused grabs and presses outside.
DROPDOWN_MENUS := $(foreach t,graphite silver,$(foreach s,100 200,$(foreach c,cm plain,dropdown-$t-$s-$c-menus)))
DROPDOWN_SCENES += $(DROPDOWN_MENUS)
.PHONY: settings-dropdown $(DROPDOWN_SCENES)
settings-dropdown: $(DROPDOWN_SCENES)
$(DROPDOWN_SCENES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(DROPDOWN_SCENES): build/lopix-settings-candidate build/dropdown-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/dropdown-observer $(subst -, ,$(patsubst dropdown-%,%,$@))

build/dropdown-observer: tests/settings_dropdown/run.fsc $(wildcard tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/integration/*.fsc tests/response/*.fsc tests/workflows/driver.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-dropdown.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
