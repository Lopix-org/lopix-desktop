include settings-candidate.mk

# Test through the public sibling path, including after the production switch.
PARITY_POINTER := parity-pointer-search parity-pointer-narrow
PARITY_NATIVE := $(PARITY_POINTER) parity-keyboard parity-search parity-narrow \
                 parity-settings parity-pins parity-relist parity-layout
.PHONY: $(PARITY_NATIVE) parity-stock parity-native settings-shell-parity
# The two profiles replace the same public executable. Re-evaluate the
# build graph after the stock run and finish on the requested selector.
.NOTPARALLEL:
settings-shell-parity: parity-stock
	$(MAKE) -f settings-shell-parity.mk parity-native
parity-stock:
	$(MAKE) SETTINGS_HOST=legacy shell-session-test
parity-native: shell-check $(PARITY_NATIVE)

$(PARITY_NATIVE): private PRIVATE_EXTRA = --setenv LOPIX_TEST_NATIVE 1 --bind "$(CURDIR)/build/$@" /gallery \
    $(if $(filter $(PARITY_POINTER),$@),--setenv LOPIX_TEST_POINTER 1) \
    $(NATIVE_BIND)
$(PARITY_NATIVE): build/parity-observe build/lopix-shell build/lopix-wm build/shell-test build/lopix-session build/lopix-settings $(NATIVE_SETTINGS)
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/shell-test $(lastword $(subst -, ,$@))

build/parity-observe: tests/settings_shell_parity/observe.fsc tests/settings_shell_parity/pixels.fsc tests/settings_frame_access/reader.fsc tests/integration/xlib.fsc $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
