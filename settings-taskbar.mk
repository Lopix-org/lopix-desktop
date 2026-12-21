include Makefile
SCENES := taskbar-preferences-48-100-plain taskbar-graphite-48-100-plain taskbar-silver-36-125-cm taskbar-silver-48-100-plain taskbar-graphite-36-125-cm taskbar-mono-48-100-plain taskbar-mono-36-125-cm
.PHONY: settings-taskbar $(SCENES)
settings-taskbar: $(SCENES)
$(SCENES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite \
	--bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /reader/usr/share:/tmp/share \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(SCENES): build/taskbar-client build/taskbar-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	rm -f build/$@/orca.log
	$(PRIVATE) timeout 75 dbus-run-session -- /build/taskbar-observer $(subst -, ,$(patsubst taskbar-%,%,$@))

build/taskbar-%: tests/settings_taskbar/%.fsc $(wildcard tests/settings_taskbar/*.fsc tests/settings_frame_access/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/settings_collection_parity/ui.fsc tests/arch_routes/state.fsc tests/shortcuts/product.fsc tests/workflows/driver.fsc src/settings/*.fsc src/settings/modules/*.fsc) $(SHARED_INPUTS) settings-taskbar.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@
