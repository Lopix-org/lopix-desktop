include mk/suites/settings/settings-candidate.mk

BARE := bare-graphite-100-plain bare-silver-100-cm bare-graphite-125-cm bare-silver-125-plain \
        bare-graphite-100-managed bare-silver-125-managedcm
.PHONY: settings-bare-close $(BARE)
settings-bare-close: $(BARE)

build/bare-test: tests/settings_bare_close/run.fsc $(wildcard tests/settings_body/reader.fsc tests/settings_frame_access/reader.fsc tests/settings_host/pointer.fsc tests/settings_journey/startup.fsc tests/settings_flows/native.fsc tests/arch_routes/*.fsc tests/integration/*.fsc tests/response/*.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-bare-close.mk | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

$(BARE): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(filter %cm,$(BARE)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(BARE): BARE_ARGS = $(subst -, ,$(patsubst bare-%,%,$@))
$(BARE): build/bare-test build/lopix-settings-candidate build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/bare-test $(BARE_ARGS)
