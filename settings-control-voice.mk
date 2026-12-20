include settings-candidate.mk

VOICE_RUNS := control-graphite control-silver control-graphite-cm control-silver-cm control-off
.NOTPARALLEL:
.PHONY: settings-control-voice $(VOICE_RUNS)
settings-control-voice: $(VOICE_RUNS)

build/control-test: tests/settings_control_voice/run.fsc $(wildcard tests/settings_control_voice/*.fsc tests/settings_host/*.fsc tests/settings_journey/startup.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc tests/integration/*.fsc tests/response/*.fsc) settings-control-voice.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

$(VOICE_RUNS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
control-graphite control-silver control-graphite-cm control-silver-cm: PRIVATE_EXTRA += --ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
control-graphite-cm control-silver-cm: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
control-silver control-silver-cm: PRIVATE_EXTRA += --setenv SILVER 1
control-off: PRIVATE_EXTRA += --setenv NO_READER 1
$(VOICE_RUNS): build/control-test build/lopix-settings-candidate build/lopix-wm build/lopix-session build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 165 dbus-run-session -- /build/control-test
