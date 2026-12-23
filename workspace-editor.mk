SETTINGS_HOST = legacy
include Makefile

.PHONY: workspace-editor
build/workspace-editor: tests/workspace_editor/run.fsc tests/shortcuts/product.fsc $(SHARED_INPUTS) workspace-editor.mk | build
	$(COMPILE) -I tests/shortcuts --check $<
	$(COMPILE) -I tests/shortcuts $< -o $@

workspace-editor: PRIVATE_EXTRA = --bind "$(CURDIR)/build/workspace-gallery" /gallery
workspace-editor: all build/workspace-editor
	mkdir -p build/workspace-gallery
	$(PRIVATE) timeout 45 dbus-run-session -- /build/workspace-editor
	$(PRIVATE) timeout 45 dbus-run-session -- /build/workspace-editor compact
