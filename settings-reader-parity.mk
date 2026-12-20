# Reuse the stock launchers, including their private namespaces and deadlines.
NATIVE_SETTINGS ?= build/lopix-settings-candidate
ifeq ($(READER_PARITY_CHILD),1)
ifneq ($(filter settings-access.mk,$(MAKEFILE_LIST)),)
build/settings-reader: src/session/store.fsc
endif
settings-access settings-access-composite reader reader-composite: PRIVATE_EXTRA += \
    --setenv LOPIX_TEST_NATIVE 1 \
    $(if $(filter build/lopix-settings,$(NATIVE_SETTINGS)),,--ro-bind "$(abspath $(NATIVE_SETTINGS))" /build/lopix-settings)
else
include settings-candidate.mk
.NOTPARALLEL: settings-reader-parity
.PHONY: native-access native-reader settings-reader-parity
settings-reader-parity: native-access native-reader
native-access native-reader: all build/lopix-shell $(NATIVE_SETTINGS)
native-access:
	$(MAKE) -f settings-access.mk -f settings-reader-parity.mk READER_PARITY_CHILD=1 settings-access settings-access-composite
native-reader:
	$(MAKE) -f reader.mk -f settings-reader-parity.mk READER_PARITY_CHILD=1 READER_DEBUG=1 reader reader-composite
endif
