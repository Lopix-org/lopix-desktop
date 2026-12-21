include Makefile

OUTPUT_CASES := outputs-host-plain outputs-host-composite
.PHONY: settings-outputs-host $(OUTPUT_CASES)
settings-outputs-host: $(OUTPUT_CASES)

build/outputs-host-test: tests/settings_outputs_host/run.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc tests/workflows/driver.fsc) $(SHARED_INPUTS) settings-outputs-host.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

$(OUTPUT_CASES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv GSETTINGS_BACKEND memory
outputs-host-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(OUTPUT_CASES): build/outputs-host-test build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/outputs-host-test
