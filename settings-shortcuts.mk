include Makefile

SHORTCUT_SCENES := shortcuts-graphite shortcuts-silver-200
.PHONY: settings-shortcuts $(SHORTCUT_SCENES)
settings-shortcuts: $(SHORTCUT_SCENES)

build/settings-shortcuts-run: tests/settings_shortcuts/run.fsc tests/displays/page.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) settings-shortcuts.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

build/lopix-keys: $(wildcard src/keys/*.fsc) $(SHARED_INPUTS) settings-shortcuts.mk | build
	$(COMPILE) src/keys/main.fsc -o $@

$(SHORTCUT_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
shortcuts-silver-200: PRIVATE_EXTRA += --setenv SILVER 1
$(SHORTCUT_SCENES): build/settings-shortcuts-run build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell build/lopix-keys
	mkdir -p build/$@
	rm -f build/$@/failure.png
	$(PRIVATE) timeout 90 dbus-run-session -- /build/settings-shortcuts-run
