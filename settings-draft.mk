include settings-outputs-host.mk
.PHONY: settings-draft

build/settings-draft-test: tests/settings_draft/run.fsc $(wildcard tests/displays/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) settings-draft.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

# Session starts it, and the test ends it.
build/lopix-powerd: src/session/power_daemon.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

settings-draft: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GSETTINGS_BACKEND memory
settings-draft: build/settings-draft-test build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell build/lopix-powerd
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/settings-draft-test
