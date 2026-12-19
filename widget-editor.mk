include Makefile

EDITOR_TESTS = widget-editor-test widget-editor-composite
.PHONY: $(EDITOR_TESTS)
widget-editor-composite: EDITOR_CM = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(EDITOR_TESTS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery $(EDITOR_CM)
$(EDITOR_TESTS): build/widget-editor-observer build/lopix-wm build/lopix-session build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/widget-editor-observer

build/widget-editor-observer: tests/widget_editor/run.fsc widget-editor.mk tests/response/close.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) $(SHELL_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
