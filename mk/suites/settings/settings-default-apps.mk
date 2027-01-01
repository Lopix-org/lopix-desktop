include Makefile

DEFAULT_APPS_SCENES := default-apps-graphite default-apps-silver-200
.PHONY: settings-default-apps $(DEFAULT_APPS_SCENES)
settings-default-apps: $(DEFAULT_APPS_SCENES)

build/default-apps: tests/settings_default_apps/run.fsc tests/displays/page.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-default-apps.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

$(DEFAULT_APPS_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
default-apps-silver-200: PRIVATE_EXTRA += --setenv SILVER 1
$(DEFAULT_APPS_SCENES): build/default-apps build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	rm -f build/$@/failure.png
	$(PRIVATE) timeout 90 dbus-run-session -- /build/default-apps
