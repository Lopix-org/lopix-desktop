include mk/suites/settings/settings-outputs-host.mk
.PHONY: settings-look

build/settings-look-test: tests/settings_look/run.fsc $(wildcard tests/settings_look/*.fsc tests/displays/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-look.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

build/settings-look-chooser: mk/suites/settings/settings-look.mk $(LIB_INPUTS) | build
	$(COMPILE) $(PORTAL_FIXTURE) -o $@

settings-look: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GSETTINGS_BACKEND memory
settings-look: build/settings-look-test build/settings-look-chooser build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 120 dbus-run-session -- /build/settings-look-test
