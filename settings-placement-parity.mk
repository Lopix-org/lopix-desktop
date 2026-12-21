include settings-candidate.mk
PLACEMENT_EDITOR ?= $(NATIVE_SETTINGS)
PLACEMENT_CASES := placement-native-desktops placement-native-normal placement-native-high
.PHONY: settings-placement-parity $(PLACEMENT_CASES)
settings-placement-parity: $(PLACEMENT_CASES)
$(PLACEMENT_CASES): PRIVATE_EXTRA = $(if $(filter-out build/lopix-settings,$(PLACEMENT_EDITOR)),--ro-bind "$(abspath $(PLACEMENT_EDITOR))" /build/lopix-settings) \
    $(if $(filter placement-native-desktops,$@),--ro-bind "$(abspath $(COMPOSITE))" /composite) \
    --bind "$(CURDIR)/build/$@" /gallery
$(PLACEMENT_CASES): build/lopix-settings $(PLACEMENT_EDITOR) build/placement-native-test build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 65 dbus-run-session -- /build/placement-native-test $(patsubst placement-native-%,%,$@) native

build/placement-native-test: tests/placement/run.fsc $(wildcard tests/settings_placement_parity/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/workflows/*.fsc src/session/*.fsc) settings-placement-parity.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
