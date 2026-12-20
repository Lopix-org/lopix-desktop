include Makefile

.PHONY: settings-preview preview-plain preview-composite
settings-preview: preview-plain preview-composite
preview-plain preview-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
preview-plain preview-composite: build/settings-preview build/lopix-wm
	mkdir -p build/$@
	$(PRIVATE) timeout 50 dbus-run-session -- /build/settings-preview $@

build/settings-preview: tests/settings_preview/run.fsc $(wildcard src/settings/*.fsc tests/settings_preview/*.fsc tests/integration/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-preview.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
