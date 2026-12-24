include settings-reads.mk

HEALTH := background-launch-delay background-focus-omit
ARRIVAL := background-apps background-appfocus background-keys background-search background-filter background-close
# The same with the first request held past the time Settings waits for it.
ARRIVAL += $(addsuffix -slow,background-apps background-appfocus background-keys background-search background-close)
.PHONY: settings-background $(HEALTH) $(ARRIVAL) background-owner
settings-background: $(HEALTH) $(ARRIVAL) background-owner

$(HEALTH) $(ARRIVAL): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
$(HEALTH): build/reads-test build/lopix-settings-candidate build/lopix-wm
	mkdir -p build/$@
	$(PRIVATE) timeout 20 dbus-run-session -- /build/reads-test $(subst -, ,$(patsubst background-%,%,$@)) ShortcutHealth

$(ARRIVAL): build/background-native build/reads-test build/lopix-settings-candidate all build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 20 dbus-run-session -- /build/background-native $(subst -, ,$(patsubst background-%,%,$@))

background-owner: build/background-owner
	$(PRIVATE) timeout 20 dbus-run-session -- /build/background-owner

build/background-%: tests/settings_background/%.fsc $(wildcard src/session/*.fsc src/settings/*.fsc tests/settings_collection_parity/ui.fsc tests/settings_frame_access/*.fsc tests/shortcuts/product.fsc tests/settings_flows/native.fsc tests/settings_flows/frame.fsc tests/integration/*.fsc tests/response/*.fsc tests/workflows/driver.fsc) $(SHARED_INPUTS) settings-background.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@
