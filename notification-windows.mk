include notifications.mk

WINDOW_INPUTS = $(wildcard src/shell/*.fsc tests/notification_windows/*.fsc tests/notifications/*.fsc) tests/integration/xlib.fsc tests/integration/process.fsc $(SESSION_NOTIFICATION_INPUTS) notification-windows.mk
build/notice-window-panel: tests/notification_windows/panel.fsc $(WINDOW_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/notice-window-test: tests/notification_windows/run.fsc $(WINDOW_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

WINDOW_TESTS = notification-windows-test notification-windows-composite
.PHONY: $(WINDOW_TESTS)
notification-windows-composite: WINDOW_CM = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(WINDOW_TESTS): PRIVATE_EXTRA = --ro-bind "$(CURDIR)/build/notice-window-panel" /build/lopix-shell --bind "$(CURDIR)/build/$@" /captures $(WINDOW_CM)
$(WINDOW_TESTS): build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notice-window-panel build/notice-window-test
	mkdir -p build/$@
	$(PRIVATE) timeout 30 dbus-run-session -- /build/notice-window-test
