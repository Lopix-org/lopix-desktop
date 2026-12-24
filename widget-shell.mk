include notifications.mk

WIDGET_SHELL_TESTS = widget-shell-test widget-shell-composite
.PHONY: $(WIDGET_SHELL_TESTS)
widget-shell-composite: WIDGET_CM = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(WIDGET_SHELL_TESTS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery $(WIDGET_CM)
$(WIDGET_SHELL_TESTS): build/widget-recovery build/widget-observer build/lopix-wm build/lopix-session build/lopix-shell build/lopix-notifications
	mkdir -p build/$@
	$(PRIVATE) /build/widget-recovery
	$(PRIVATE) timeout 50 dbus-run-session -- /build/widget-observer

build/widget-observer: tests/widget_shell/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc widget-shell.mk tests/response/close.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) $(SHELL_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

build/widget-recovery: tests/widget_shell/recovery.fsc widget-shell.mk $(SHELL_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
