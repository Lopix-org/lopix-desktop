include settings-entry.mk
LOOKUP := lookup-graphite lookup-silver
.PHONY: settings-lookup-voice $(LOOKUP)
settings-lookup-voice: $(LOOKUP)
build/lookup-test: tests/settings_lookup_voice/run.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc) settings-lookup-voice.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
$(LOOKUP): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery $(NATIVE_BIND) --setenv XDG_DATA_HOME /tmp/data
lookup-silver: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(LOOKUP): build/lookup-test build/lopix-settings-candidate all build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/lookup-test
