include settings-candidate.mk
PERSONAL_EDITOR ?= $(NATIVE_SETTINGS)
PERSONAL_CASES := $(foreach size,1024 1920,$(foreach theme,graphite silver,$(foreach mode,normal large scale,$(foreach layout,classic compact dual,native-qa-$(size)-$(theme)-$(mode)-$(layout)))))
PERSONAL_GESTURES := $(addprefix native-gesture-,restore switch edit replace held rapid)
PERSONAL_ALL := $(PERSONAL_CASES) $(PERSONAL_GESTURES)
.PHONY: settings-personal-parity native-personalization native-gestures $(PERSONAL_ALL)
settings-personal-parity: native-personalization native-gestures
native-personalization: $(PERSONAL_CASES)
native-gestures: $(PERSONAL_GESTURES)
$(PERSONAL_CASES): PERSONAL_ARGS = $(subst -, ,$(patsubst native-qa-%,%,$@))
$(PERSONAL_GESTURES): PERSONAL_ARGS = 1024 graphite gesture $(patsubst native-%,%,$@)
$(PERSONAL_ALL): PRIVATE_EXTRA = \
    $(if $(filter-out build/lopix-settings,$(PERSONAL_EDITOR)),--ro-bind "$(abspath $(PERSONAL_EDITOR))" /build/lopix-settings) \
    --bind "$(CURDIR)/build/$@" /gallery
$(PERSONAL_ALL): all build/lopix-shell $(PERSONAL_EDITOR) build/personal-native
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/personal-native $(PERSONAL_ARGS) native >build/$@/actions.log; \
	    status=$$?; cat build/$@/actions.log; exit $$status

build/personal-native: tests/personalization/run.fsc $(wildcard tests/settings_personal_parity/*.fsc tests/integration/*.fsc) settings-personal-parity.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

# Deliberately run the original input sequence with the selected editor.
.PHONY: personal-original
personal-original: PRIVATE_EXTRA = \
    $(if $(filter-out build/lopix-settings,$(PERSONAL_EDITOR)),--ro-bind "$(abspath $(PERSONAL_EDITOR))" /build/lopix-settings) \
    --bind "$(CURDIR)/build/$@" /gallery
personal-original: all build/lopix-shell $(PERSONAL_EDITOR) build/personal-native
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/personal-native 1024 graphite normal classic >build/$@/actions.log
