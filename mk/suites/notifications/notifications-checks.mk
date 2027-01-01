include mk/suites/notifications/notifications.mk

# notification-bus
BUS_INPUTS = $(wildcard src/shell/notice*.fsc tests/notification_bus/*.fsc tests/bus_hold/*.fsc) $(SESSION_NOTIFICATION_INPUTS) mk/suites/notifications/notifications-checks.mk

$(call test-program,notice-bus-panel,notification_bus/panel,$(BUS_INPUTS))
$(call test-program,notice-bus-test,notification_bus/run,$(BUS_INPUTS))

.PHONY: notification-bus-check notification-bus-test
notification-bus-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/notification_bus/panel.fsc
	$(COMPILE) -I tests --check tests/notification_bus/run.fsc
notification-bus-test: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/build/notice-bus-panel" /build/lopix-shell
notification-bus-test: notification-bus-check build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notice-bus-panel build/notice-bus-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/notice-bus-test

# notification-dnd
$(call test-program,notification-dnd-test,notification_dnd/run,$(wildcard tests/notifications/*.fsc) $(wildcard src/session/*.fsc) $(NOTIFICATION_INPUTS) mk/suites/notifications/notifications-checks.mk)

.PHONY: notification-dnd-check notification-dnd-test
notification-dnd-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/notification_dnd/run.fsc
	$(COMPILE) --check src/session/main.fsc
	$(COMPILE) --check src/notifications/main.fsc
	$(COMPILE) --check src/session/launcher.fsc

notification-dnd-test: notification-dnd-check build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notification-dnd-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/notification-dnd-test

# notification-shell
LIVE_INPUTS = $(SESSION_NOTIFICATION_INPUTS) $(wildcard tests/integration/*.fsc) mk/suites/notifications/notifications-checks.mk
$(call test-program,notification-shell-test,notification_shell/run,tests/task_menu/xmenu.fsc tests/live/harness.fsc $(LIVE_INPUTS))

LIVE_TESTS = notification-shell-test
.PHONY: $(LIVE_TESTS)
$(LIVE_TESTS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/captures-$@" /captures --ro-bind "$(abspath $(COMPOSITE))" /composite
$(LIVE_TESTS): build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notification-shell-test
	mkdir -p build/captures-$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/notification-shell-test

# notification-windows
WINDOW_INPUTS = $(wildcard src/shell/*.fsc tests/notification_windows/*.fsc tests/notifications/*.fsc) tests/integration/xlib.fsc tests/integration/process.fsc $(SESSION_NOTIFICATION_INPUTS) mk/suites/notifications/notifications-checks.mk
$(call test-program,notice-window-panel,notification_windows/panel,$(WINDOW_INPUTS))
$(call test-program,notice-window-test,notification_windows/run,$(WINDOW_INPUTS))

WINDOW_TESTS = notification-windows-test
.PHONY: $(WINDOW_TESTS)
$(WINDOW_TESTS): PRIVATE_EXTRA = --ro-bind "$(CURDIR)/build/notice-window-panel" /build/lopix-shell --bind "$(CURDIR)/build/$@" /captures --ro-bind "$(abspath $(COMPOSITE))" /composite
$(WINDOW_TESTS): build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notice-window-panel build/notice-window-test
	mkdir -p build/$@
	$(PRIVATE) timeout 30 dbus-run-session -- /build/notice-window-test
