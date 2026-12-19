include Makefile

.PHONY: handler-editor-test
build/handler-editor-test: tests/handler_editor/run.fsc $(SHARED_INPUTS) tests/shortcuts/product.fsc handler-editor.mk | build
	$(COMPILE) -I tests/shortcuts $< -o $@
handler-editor-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/handler-gallery" /gallery --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
handler-editor-test: all build/handler-editor-test
	mkdir -p build/handler-gallery
	$(PRIVATE) timeout 30 dbus-run-session -- /build/handler-editor-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/handler-editor-test light
	$(PRIVATE) timeout 30 dbus-run-session -- /build/handler-editor-test compact
