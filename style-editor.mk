SETTINGS_HOST = legacy
include Makefile

.PHONY: style-editor-test style-editor-gallery
build/style-editor-test: tests/style_editor/run.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) style-editor.mk | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

style-editor-test: build/style-editor-test build/lopix-session build/lopix-settings
	$(PRIVATE) timeout 35 dbus-run-session -- /build/style-editor-test
	$(PRIVATE) timeout 20 dbus-run-session -- /build/style-editor-test expiry

style-editor-gallery: PRIVATE_EXTRA = --bind "$(CURDIR)/build/styles" /gallery
style-editor-gallery: build/style-editor-test build/lopix-session build/lopix-settings
	mkdir -p build/styles
	$(PRIVATE) timeout 35 dbus-run-session -- /build/style-editor-test
