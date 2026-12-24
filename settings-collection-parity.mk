include settings-candidate.mk

COLLECTION_EDITOR ?= $(NATIVE_SETTINGS)
COLLECTION_CASES := collection-shortcuts
.PHONY: settings-collection-parity $(COLLECTION_CASES)
settings-collection-parity: $(COLLECTION_CASES)

# Keep the original entry point. Only the editor profile is overlaid.
COLLECTION_INPUTS = $(wildcard tests/settings_collection_parity/*.fsc tests/settings_action_recovery/text.fsc tests/shortcuts/product.fsc tests/shortcuts/editor_test.fsc tests/shortcuts/shortcut_profile.fsc \
    tests/settings_frame_access/reader.fsc tests/integration/xlib.fsc src/settings/*.fsc src/session/*.fsc) \
    $(SHARED_INPUTS) settings-collection-parity.mk
build/collection-shortcuts: tests/shortcuts/run.fsc
build/collection-shortcuts: PROFILE = --overlay tests/shortcuts/shortcut_profile.fsc tests/settings_collection_parity/shortcuts.fsc
build/collection-shortcuts: $(COLLECTION_INPUTS) | build
	$(COMPILE) -I tests -I tests/shortcuts $(PROFILE) --check $(filter %/run.fsc,$^)
	$(COMPILE) -I tests -I tests/shortcuts $(PROFILE) $(filter %/run.fsc,$^) -o $@

collection-shortcuts: build/collection-shortcuts
collection-shortcuts: OBSERVER = collection-shortcuts live editor
$(COLLECTION_CASES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-gallery" /gallery \
    $(if $(filter-out build/lopix-settings,$(COLLECTION_EDITOR)),--ro-bind "$(abspath $(COLLECTION_EDITOR))" /build/lopix-settings)
$(COLLECTION_CASES): all build/lopix-shell $(COLLECTION_EDITOR)
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 80 dbus-run-session -- /build/$(OBSERVER)
