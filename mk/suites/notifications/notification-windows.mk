include mk/suites/notifications/notifications.mk

WINDOW_INPUTS = $(wildcard src/shell/*.fsc tests/notification_windows/*.fsc tests/notifications/*.fsc) tests/integration/xlib.fsc tests/integration/process.fsc $(SESSION_NOTIFICATION_INPUTS) mk/suites/notifications/notification-windows.mk
$(call test-program,notice-window-panel,notification_windows/panel,$(WINDOW_INPUTS))
$(call test-program,notice-window-test,notification_windows/run,$(WINDOW_INPUTS))

WINDOW_TESTS = notification-windows-test
.PHONY: $(WINDOW_TESTS)
$(WINDOW_TESTS): PRIVATE_EXTRA = --ro-bind "$(CURDIR)/build/notice-window-panel" /build/lopix-shell --bind "$(CURDIR)/build/$@" /captures --ro-bind "$(abspath $(COMPOSITE))" /composite
$(WINDOW_TESTS): build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notice-window-panel build/notice-window-test
	mkdir -p build/$@
	$(PRIVATE) timeout 30 dbus-run-session -- /build/notice-window-test
