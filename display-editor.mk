# The classic editor. The shipped one has its own suites.
SETTINGS_HOST = legacy
include Makefile
include tests/settings_display_parity/access.mk

DISPLAY_TESTS = display-editor display-editor-composite display-editor-scaled
.PHONY: $(DISPLAY_TESTS)
display-editor-scaled: DISPLAY_ARGS = scaled
display-editor-composite: DISPLAY_CM = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(DISPLAY_TESTS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery $(DISPLAY_CM)
$(DISPLAY_TESTS): build/display-editor-test build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	mkdir -p build/$@
	$(PRIVATE) timeout 65 dbus-run-session -- /build/display-editor-test $(DISPLAY_ARGS)

build/display-editor-test: tests/display_editor/run.fsc tests/settings_input/clipboard.fsc tests/settings_flows/native.fsc src/settings/monitors.fsc display-editor.mk tests/response/close.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) | build
	$(DISPLAY_COMPILE) --check $<
	$(DISPLAY_COMPILE) $< -o $@
build/display-editor-test: $(DISPLAY_INPUTS)
