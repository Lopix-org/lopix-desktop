include Makefile

build/outputs-host-test: tests/settings_document_references/measure.fsc
OUTPUT_CASES := outputs-host-plain outputs-host-composite
OUTPUT_DUAL := outputs-loss-plain outputs-loss-composite
.PHONY: settings-outputs-host $(OUTPUT_CASES) $(OUTPUT_DUAL)
settings-outputs-host: $(OUTPUT_CASES) $(OUTPUT_DUAL)

build/outputs-host-test: tests/settings_outputs_host/run.fsc $(wildcard tests/displays/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc tests/workflows/driver.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-outputs-host.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

$(OUTPUT_CASES) $(OUTPUT_DUAL): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv GSETTINGS_BACKEND memory
outputs-host-composite outputs-loss-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite --setenv SILVER 1
$(OUTPUT_CASES) $(OUTPUT_DUAL): build/outputs-host-test build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
$(OUTPUT_CASES):
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/outputs-host-test

build/outputs-host-auth: tests/settings_display_parity/auth.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

$(OUTPUT_DUAL): PRIVATE_EXTRA += --setenv DISPLAY :99 --dir /var/lib/xkb \
	--tmpfs /etc/X11 --tmpfs /usr/share/X11/xorg.conf.d --dir /etc/X11/xorg.conf.d \
	--ro-bind "$(CURDIR)/tests/display_drivers/dummy.conf" /etc/X11/xorg.conf \
	--tmpfs /usr/lib/xorg/modules/xlibre-25/drivers \
	--ro-bind "$(DUMMY_DRIVERS)/dummy_drv.so" /usr/lib/xorg/modules/xlibre-25/drivers/dummy_drv.so \
	--ro-bind "$(XLIBRE)" /Xorg --ro-bind "$(XINIT)" /real-xinit \
	--ro-bind "$(CURDIR)/build/outputs-host-test" /probe
$(OUTPUT_DUAL): build/outputs-host-auth
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/outputs-host-auth >build/$@/run.log 2>&1
	grep -Fx "PASS connector loss and explicit recovery" build/$@/run.log
