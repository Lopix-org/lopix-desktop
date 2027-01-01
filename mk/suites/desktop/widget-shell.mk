include mk/suites/notifications/notifications.mk

WIDGET_SHELL_TESTS = widget-shell-test
.PHONY: $(WIDGET_SHELL_TESTS)
$(WIDGET_SHELL_TESTS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite
$(WIDGET_SHELL_TESTS): build/widget-recovery build/widget-observer build/lopix-wm build/lopix-session build/lopix-shell build/lopix-notifications
	mkdir -p build/$@
	$(PRIVATE) /build/widget-recovery
	$(PRIVATE) timeout 50 dbus-run-session -- /build/widget-observer

build/widget-observer: tests/widget_shell/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc mk/suites/desktop/widget-shell.mk tests/response/close.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) $(SHELL_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

$(call test-program,widget-recovery,widget_shell/recovery,mk/suites/desktop/widget-shell.mk $(SHELL_INPUTS))
