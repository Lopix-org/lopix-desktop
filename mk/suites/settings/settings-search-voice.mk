include mk/suites/settings/settings-candidate.mk
VOICE_RUNS := search-key search-pointer
.NOTPARALLEL:
.PHONY: settings-search-voice $(VOICE_RUNS)
settings-search-voice: $(VOICE_RUNS)

build/search-voice-test: tests/settings_search_voice/run.fsc $(wildcard tests/settings_search_voice/*.fsc tests/settings_host/*.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc tests/integration/*.fsc tests/response/*.fsc) mk/suites/settings/settings-search-voice.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

$(VOICE_RUNS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
search-key search-pointer: PRIVATE_EXTRA += $(READER_ENV) \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
search-pointer: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(VOICE_RUNS): build/search-voice-test build/lopix-settings-candidate build/lopix-wm build/lopix-session build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 165 dbus-run-session -- /build/search-voice-test
