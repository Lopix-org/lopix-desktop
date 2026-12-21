include Makefile

ACCESS_RUNS := native-access-graphite native-access-silver-cm native-access-graphite-cm native-access-silver \
               native-access-309 native-access-320-silver-cm
.PHONY: settings-native-access $(ACCESS_RUNS)
settings-native-access: $(ACCESS_RUNS)

build/native-access-test: tests/settings_native_access/run.fsc $(wildcard tests/settings_host/*.fsc tests/settings_journey/startup.fsc tests/settings_input/clipboard.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc) settings-native-access.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

build/native-access-test: tests/settings_document_references/measure.fsc

$(ACCESS_RUNS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(filter %-cm,$(ACCESS_RUNS)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(filter %silver %silver-cm,$(ACCESS_RUNS)): PRIVATE_EXTRA += --setenv SILVER 1
native-access-309 native-access-320-silver-cm: PRIVATE_EXTRA += --setenv SHORT 1
$(ACCESS_RUNS): build/native-access-test build/lopix-settings build/lopix-wm build/lopix-session build/lopix-shell
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	mkdir -p build/$@
	$(PRIVATE) timeout 100 dbus-run-session -- /build/native-access-test
