include settings-candidate.mk

# Use the public sibling path even when the candidate is under review.
NATIVE_SETTINGS ?= build/lopix-settings-candidate
PARITY_SEARCH := parity-search parity-narrow
.PHONY: $(PARITY_SEARCH)
$(PARITY_SEARCH): private PRIVATE_EXTRA = --setenv LOPIX_TEST_NATIVE 1 --bind "$(CURDIR)/build/$@" /gallery $(if $(filter build/lopix-settings,$(NATIVE_SETTINGS)),,--ro-bind "$(abspath $(NATIVE_SETTINGS))" /build/lopix-settings)
$(PARITY_SEARCH): build/lopix-shell build/lopix-wm build/shell-test build/lopix-session build/lopix-settings $(NATIVE_SETTINGS)
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/shell-test $(patsubst parity-%,%,$@)
