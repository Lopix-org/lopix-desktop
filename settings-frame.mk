include Makefile

.PHONY: settings-frame frame-native frame-composite
settings-frame: frame-native frame-composite
build/settings-frame: tests/settings_frame/run.fsc src/settings/frame.fsc settings-frame.mk $(SHARED_INPUTS) $(wildcard tests/integration/*.fsc) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

frame-native frame-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
frame-native frame-composite: build/settings-frame build/lopix-wm
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/settings-frame $@
