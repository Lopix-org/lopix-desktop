SETTINGS_HOST = legacy
include Makefile

.PHONY: handler-editor-test handler-editor-composite
build/handler-editor-test: tests/handler_editor/run.fsc $(SHARED_INPUTS) tests/shortcuts/product.fsc handler-editor.mk | build
	$(COMPILE) -I tests/shortcuts $< -o $@
handler-editor-test: GALLERY = handler-gallery
handler-editor-composite: GALLERY = handler-composite-gallery
handler-editor-test handler-editor-composite: private PRIVATE_EXTRA = --bind "$(CURDIR)/build/$(GALLERY)" /gallery --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
handler-editor-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
handler-editor-test handler-editor-composite: all build/handler-editor-test
	mkdir -p build/$(GALLERY)
	$(PRIVATE) timeout 30 dbus-run-session -- /build/handler-editor-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/handler-editor-test light
	$(PRIVATE) timeout 30 dbus-run-session -- /build/handler-editor-test compact

.PHONY: handler-editor-startup
build/handler-editor-startup: tests/handler_editor/startup.fsc handler-editor.mk | build
	$(COMPILE) $< -o $@
handler-editor-startup: build/lopix-settings build/handler-editor-startup
	$(PRIVATE) timeout 15 dbus-run-session -- /build/handler-editor-startup
handler-editor-test: handler-editor-startup
