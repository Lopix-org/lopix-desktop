# The rebuilt pages whose preferences Session keeps, each in the whole Settings
# window: Graphite at 100 percent and Silver at 200.
include Makefile

CUSTOM_PAGES := wallpaper window-behavior zones mouse-keyboard printers app-themes searching
CUSTOM_SCENES := $(foreach p,$(CUSTOM_PAGES),custom-$(p)-graphite custom-$(p)-silver-200)
.PHONY: settings-custom $(CUSTOM_PAGES:%=settings-%) $(CUSTOM_SCENES)
settings-custom: $(CUSTOM_SCENES)
$(CUSTOM_PAGES:%=settings-%): settings-%: custom-%-graphite custom-%-silver-200

build/custom-%: tests/settings_custom/%.fsc $(wildcard tests/settings_custom/*.fsc) tests/displays/page.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) settings-custom.mk | build
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

$(CUSTOM_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@.out" /gallery --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv XDG_CONFIG_HOME /tmp/home/.config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
# Never a real printer. Both commands are the fixture.
custom-printers-graphite custom-printers-silver-200: PRIVATE_EXTRA += --overlay-src /usr/bin --tmp-overlay /usr/bin --ro-bind "$(CURDIR)/build/customization-cups-fixture" /usr/bin/lpstat --ro-bind "$(CURDIR)/build/customization-cups-fixture" /usr/bin/cancel
custom-printers-graphite custom-printers-silver-200: build/customization-cups-fixture
build/customization-cups-fixture: tests/customization/cups_fixture.fsc settings-custom.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
$(CUSTOM_PAGES:%=custom-%-silver-200): PRIVATE_EXTRA += --setenv SILVER 1
$(CUSTOM_PAGES:%=custom-%-graphite): custom-%-graphite: build/custom-% build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@.out
	rm -f build/$@.out/failure.png
	$(PRIVATE) timeout 90 dbus-run-session -- /build/custom-$*
$(CUSTOM_PAGES:%=custom-%-silver-200): custom-%-silver-200: build/custom-% build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@.out
	rm -f build/$@.out/failure.png
	$(PRIVATE) timeout 90 dbus-run-session -- /build/custom-$*
