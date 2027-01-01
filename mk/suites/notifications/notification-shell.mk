include mk/suites/notifications/notifications.mk

LIVE_INPUTS = $(SESSION_NOTIFICATION_INPUTS) $(wildcard tests/integration/*.fsc) mk/suites/notifications/notification-shell.mk
$(call test-program,notification-shell-test,notification_shell/run,tests/task_menu/xmenu.fsc tests/live/harness.fsc $(LIVE_INPUTS))

LIVE_TESTS = notification-shell-test
.PHONY: $(LIVE_TESTS)
$(LIVE_TESTS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/captures-$@" /captures --ro-bind "$(abspath $(COMPOSITE))" /composite
$(LIVE_TESTS): build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notification-shell-test
	mkdir -p build/captures-$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/notification-shell-test
