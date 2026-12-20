include settings-candidate.mk
COLLECTION_EDITOR ?= build/lopix-settings-candidate
COLLECTION_CASES := collection-workspaces collection-compact collection-shortcuts
.PHONY: settings-collection-parity $(COLLECTION_CASES)
settings-collection-parity: $(COLLECTION_CASES)
COLLECTION_INPUTS = $(wildcard tests/settings_collection_parity/*.fsc tests/shortcuts/*.fsc tests/settings_frame_access/reader.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-collection-parity.mk
build/collection-workspaces: tests/workspace_editor/run.fsc tests/workspace_editor/workspace_profile.fsc $(COLLECTION_INPUTS) | build
	$(COMPILE) -I tests/shortcuts -I tests --overlay tests/workspace_editor/workspace_profile.fsc tests/settings_collection_parity/workspaces.fsc $< -o $@
build/collection-shortcuts: tests/shortcuts/run.fsc $(COLLECTION_INPUTS) | build
	$(COMPILE) -I tests -I tests/shortcuts --overlay tests/shortcuts/shortcut_profile.fsc tests/settings_collection_parity/shortcuts.fsc $< -o $@
$(COLLECTION_CASES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-gallery" /gallery \
    $(if $(filter-out build/lopix-settings,$(COLLECTION_EDITOR)),--ro-bind "$(abspath $(COLLECTION_EDITOR))" /build/lopix-settings)
$(COLLECTION_CASES): all build/lopix-shell $(COLLECTION_EDITOR)
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 65 dbus-run-session -- /build/$(if $(filter collection-shortcuts,$@),collection-shortcuts live editor,collection-workspaces $(if $(filter collection-compact,$@),compact))
collection-workspaces collection-compact: build/collection-workspaces
collection-shortcuts: build/collection-shortcuts
