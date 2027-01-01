include Makefile

ACCESS_RUNS := native-access-graphite native-access-silver-cm native-access-graphite-cm native-access-silver \
               native-access-311 native-access-320-silver-cm
.PHONY: settings-native-access $(ACCESS_RUNS)
settings-native-access: $(ACCESS_RUNS)

build/native-access-test: tests/settings_native_access/run.fsc $(wildcard tests/settings_host/*.fsc tests/settings_journey/startup.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc) mk/suites/settings/settings-native-access.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

build/native-access-test: tests/settings_document_references/measure.fsc

$(ACCESS_RUNS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	$(READER_ENV) \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(filter %-cm,$(ACCESS_RUNS)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(filter %silver %silver-cm,$(ACCESS_RUNS)): PRIVATE_EXTRA += --setenv SILVER 1
native-access-311 native-access-320-silver-cm: PRIVATE_EXTRA += --setenv SHORT 1
$(ACCESS_RUNS): build/native-access-test build/lopix-settings build/lopix-wm build/lopix-session build/lopix-shell
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	mkdir -p build/$@
	$(PRIVATE) timeout 100 dbus-run-session -- /build/native-access-test
