include Makefile
SCENES := handlers-host-graphite-48-100-plain handlers-host-silver-36-125-cm handlers-host-silver-48-100-plain handlers-host-graphite-36-125-cm handlers-host-mono-48-100-plain handlers-host-mono-36-125-cm
.PHONY: settings-handlers-host $(SCENES)
settings-handlers-host: $(SCENES)
$(SCENES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite \
	--bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix --setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /reader/usr/share:/tmp/share \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(SCENES): build/lopix-settings build/handlers-host-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	rm -f build/$@/orca.log
	$(PRIVATE) timeout 75 dbus-run-session -- /build/handlers-host-observer $(subst -, ,$(patsubst handlers-host-%,%,$@))

build/handlers-host-%: tests/settings_handlers_host/%.fsc $(wildcard tests/settings_handlers_host/*.fsc tests/settings_frame_access/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc src/settings/*.fsc src/settings/modules/*.fsc) $(SHARED_INPUTS) settings-handlers-host.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

build/handlers-host-observer: tests/settings_document_references/measure.fsc

.PHONY: handlers-host-recovery
settings-handlers-host: handlers-host-recovery
handlers-host-recovery: build/handlers-host-recovery
	$(PRIVATE) timeout 15 dbus-run-session -- /build/handlers-host-recovery
