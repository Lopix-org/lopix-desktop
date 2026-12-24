include notifications.mk

LIVE_INPUTS = $(SESSION_NOTIFICATION_INPUTS) $(wildcard tests/integration/*.fsc) notification-shell.mk
build/notification-shell-test: tests/notification_shell/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(LIVE_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

LIVE_TESTS = notification-shell-test notification-shell-composite
.PHONY: $(LIVE_TESTS)
notification-shell-composite: LIVE_CM = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(LIVE_TESTS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/captures-$@" /captures $(LIVE_CM)
$(LIVE_TESTS): build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notification-shell-test
	mkdir -p build/captures-$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/notification-shell-test
