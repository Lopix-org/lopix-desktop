include Makefile

VIEW_SCENES := outputs-view-graphite outputs-view-silver-200 outputs-view-large-125 outputs-view-twins
.PHONY: settings-output-view $(VIEW_SCENES)
settings-output-view: $(VIEW_SCENES)

build/outputs-view: tests/settings_output_view/run.fsc tests/displays/page.fsc tests/displays/adaptive.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-output-view.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

$(VIEW_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
# Orca listens in one scene.
outputs-view-graphite: PRIVATE_EXTRA += --setenv VOICE 1 --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share
outputs-view-silver-200: PRIVATE_EXTRA += --setenv SILVER 1 --setenv PERCENT 200
outputs-view-large-125: PRIVATE_EXTRA += --setenv LARGE 1 --setenv PERCENT 125
outputs-view-twins: PRIVATE_EXTRA += --setenv TWINS 1
$(VIEW_SCENES): build/outputs-view build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	rm -f build/$@/orca.log build/$@/failure.png
	$(PRIVATE) timeout 90 dbus-run-session -- /build/outputs-view
