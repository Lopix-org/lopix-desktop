include Makefile

READABILITY := readability-graphite-plain readability-silver-plain readability-graphite-cm readability-silver-cm
RAPID := readability-rapid-plain readability-rapid-cm
.PHONY: settings-readability-qa settings-readability-rapid $(READABILITY) $(RAPID)
.NOTPARALLEL: settings-readability-qa settings-readability-rapid
settings-readability-rapid: $(RAPID)
settings-readability-qa: $(READABILITY)
$(READABILITY) $(RAPID): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(filter %-cm,$(READABILITY) $(RAPID)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(filter readability-silver-%,$(READABILITY)) $(RAPID): PRIVATE_EXTRA += --setenv SILVER 1
$(RAPID): PRIVATE_EXTRA += --setenv RAPID 1
$(READABILITY) $(RAPID): build/readability-qa build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	mkdir -p build/$@
	rm -f build/$@/orca.log
	$(PRIVATE) timeout 100 dbus-run-session -- /build/readability-qa

build/readability-qa: tests/settings_readability_qa/run.fsc $(wildcard tests/settings_readability_qa/*.fsc tests/settings_panel_qa/evidence.fsc tests/settings_collection_parity/ui.fsc tests/settings_journey/startup.fsc tests/settings_host/*.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc tests/integration/*.fsc tests/response/*.fsc tests/shortcuts/product.fsc tests/arch_routes/state.fsc tests/workflows/driver.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-readability-qa.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@
