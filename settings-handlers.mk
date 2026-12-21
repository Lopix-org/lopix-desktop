include Makefile
SCENES := handlers-graphite-48-100-plain handlers-silver-36-125-cm handlers-silver-48-100-plain handlers-graphite-36-125-cm handlers-mono-48-100-plain handlers-mono-36-125-cm
.PHONY: settings-handlers $(SCENES)
settings-handlers: $(SCENES)
$(SCENES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite \
	--bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix --setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /reader/usr/share:/tmp/share \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(SCENES): build/handlers-client build/handlers-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	rm -f build/$@/orca.log
	$(PRIVATE) timeout 75 dbus-run-session -- /build/handlers-observer $(subst -, ,$(patsubst handlers-%,%,$@))

build/handlers-%: tests/settings_handlers/%.fsc $(wildcard tests/settings_handlers/*.fsc tests/settings_frame_access/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc src/settings/*.fsc src/settings/modules/*.fsc) $(SHARED_INPUTS) settings-handlers.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@
