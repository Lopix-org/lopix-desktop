include settings-candidate.mk

VOICE_RUNS := voice-graphite voice-silver voice-off
.NOTPARALLEL:
.PHONY: voice-expiry settings-preview-voice $(VOICE_RUNS)
settings-preview-voice: $(VOICE_RUNS)

build/voice-test: tests/settings_preview_voice/run.fsc $(wildcard tests/settings_preview_voice/*.fsc tests/settings_host/*.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc tests/integration/*.fsc tests/response/*.fsc) settings-preview-voice.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

voice-expiry $(VOICE_RUNS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
voice-expiry voice-graphite voice-silver: PRIVATE_EXTRA += --ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
voice-silver: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
voice-expiry: PRIVATE_EXTRA += --setenv WAIT_EXPIRY 1
voice-off: PRIVATE_EXTRA += --setenv NO_READER 1
voice-expiry $(VOICE_RUNS): build/voice-test build/lopix-settings-candidate build/lopix-wm build/lopix-session build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 165 dbus-run-session -- /build/voice-test
