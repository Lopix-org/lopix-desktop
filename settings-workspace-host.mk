include Makefile
SCENES := workspace-host-graphite-48-100-plain workspace-host-silver-36-125-cm workspace-host-silver-48-100-plain workspace-host-graphite-36-125-cm workspace-host-mono-48-100-plain workspace-host-mono-36-125-cm
.PHONY: settings-workspace-host $(SCENES)
settings-workspace-host: $(SCENES)
$(SCENES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite \
	--bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /reader/usr/share:/tmp/share \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(SCENES): build/lopix-settings build/workspace-host-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	rm -f build/$@/orca.log
	$(PRIVATE) timeout 75 dbus-run-session -- /build/workspace-host-observer $(subst -, ,$(patsubst workspace-host-%,%,$@))

build/workspace-host-%: tests/settings_workspace_host/%.fsc $(wildcard tests/settings_workspace_host/*.fsc tests/settings_members/*.fsc tests/settings_frame_access/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/settings_collection_parity/ui.fsc tests/settings_action_recovery/text.fsc tests/shortcuts/product.fsc tests/workflows/driver.fsc src/settings/*.fsc src/settings/modules/*.fsc) $(SHARED_INPUTS) settings-workspace-host.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

build/workspace-host-observer: tests/settings_document_references/measure.fsc
