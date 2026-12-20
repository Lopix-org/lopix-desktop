include settings-candidate.mk

# Test through the public sibling path, including after the production switch.
NATIVE_SETTINGS ?= build/lopix-settings-candidate
PARITY_POINTER := parity-pointer-search parity-pointer-narrow
PARITY_NATIVE := $(PARITY_POINTER) parity-keyboard parity-search parity-narrow \
                 parity-settings parity-pins parity-relist parity-layout
.PHONY: $(PARITY_NATIVE) parity-stock parity-native settings-shell-parity
settings-shell-parity: parity-stock parity-native
parity-stock: shell-session-test
parity-native: shell-check $(PARITY_NATIVE)

$(PARITY_NATIVE): private PRIVATE_EXTRA = --setenv LOPIX_TEST_NATIVE 1 --bind "$(CURDIR)/build/$@" /gallery \
    $(if $(filter $(PARITY_POINTER),$@),--setenv LOPIX_TEST_POINTER 1) \
    $(if $(filter build/lopix-settings,$(NATIVE_SETTINGS)),,--ro-bind "$(abspath $(NATIVE_SETTINGS))" /build/lopix-settings)
$(PARITY_NATIVE): build/parity-observe build/lopix-shell build/lopix-wm build/shell-test build/lopix-session build/lopix-settings $(NATIVE_SETTINGS)
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/shell-test $(lastword $(subst -, ,$@))

build/parity-observe: tests/settings_shell_parity/observe.fsc tests/settings_shell_parity/pixels.fsc tests/settings_frame_access/reader.fsc tests/integration/xlib.fsc $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
