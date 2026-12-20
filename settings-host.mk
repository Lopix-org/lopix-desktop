include settings-candidate.mk
POINTER_SCENES := pointer-graphite pointer-silver fresh-graphite fresh-silver reference-graphite reference-silver
.PHONY: $(POINTER_SCENES) host-pointer host-reference
host-pointer: pointer-graphite pointer-silver fresh-graphite fresh-silver
host-reference: reference-graphite reference-silver

.PHONY: settings-host host-graphite host-silver
settings-host: host-graphite host-silver
build/host-observer: tests/settings_host/observer.fsc $(wildcard tests/settings_host/*.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc tests/integration/*.fsc tests/response/*.fsc) settings-host.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

host-graphite host-silver $(POINTER_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
host-silver $(filter %silver,$(POINTER_SCENES)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
host-graphite host-silver $(POINTER_SCENES): build/host-observer build/lopix-settings-candidate build/lopix-wm build/lopix-session build/lopix-shell
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/host-observer

.PHONY: host-model
settings-host: host-model
host-model: build/host-model
	$(PRIVATE) timeout 15 dbus-run-session -- /build/host-model
build/host-model: tests/settings_host/model.fsc $(wildcard src/settings/*.fsc) settings-host.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

$(POINTER_SCENES): PRIVATE_EXTRA += --setenv POINTER_TEST 1
fresh-graphite fresh-silver: PRIVATE_EXTRA += --setenv PRESTART 1
reference-graphite reference-silver: PRIVATE_EXTRA += --setenv REFERENCE_X 1
