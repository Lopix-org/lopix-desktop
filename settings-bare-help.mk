include Makefile

.PHONY: settings-bare-help
settings-bare-help: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
settings-bare-help: build/bare-help-test build/lopix-settings build/lopix-session
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/bare-help-test

build/bare-help-test: tests/settings_bare_help/run.fsc $(wildcard src/settings/*.fsc src/settings/modules/*.fsc tests/integration/*.fsc tests/settings_collection_parity/ui.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc tests/shortcuts/product.fsc tests/arch_routes/state.fsc tests/response/*.fsc) $(SHARED_INPUTS) settings-bare-help.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@
