include Makefile

NOTIFICATION_INPUTS = $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) notifications.mk
build/lopix-notifications: src/notifications/main.fsc $(NOTIFICATION_INPUTS) | build
	$(COMPILE) $< -o $@
build/notifications-test: tests/notifications/run.fsc $(wildcard tests/notifications/*.fsc) $(NOTIFICATION_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: notifications-check notifications-test
notifications-check: $(LIB_INPUTS)
	$(COMPILE) --check src/notifications/main.fsc
	$(COMPILE) -I tests --check tests/notifications/run.fsc
notifications-test: notifications-check build/lopix-notifications build/notifications-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/notifications-test

SESSION_NOTIFICATION_INPUTS = tests/notifications/client.fsc $(NOTIFICATION_INPUTS)
build/notification-panel: tests/notification_session/panel.fsc $(SESSION_NOTIFICATION_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/notification-session-test: tests/notification_session/run.fsc $(SESSION_NOTIFICATION_INPUTS) $(wildcard src/session/*.fsc) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: notification-session-test
notification-session-test: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/build/notification-panel" /build/lopix-shell \
	--ro-bind "$(CURDIR)/build/lopix-session" /missing/lopix-session \
	--ro-bind "$(CURDIR)/build/lopix-wm" /missing/lopix-wm \
	--ro-bind "$(CURDIR)/build/notification-panel" /missing/lopix-shell
notification-session-test: build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notification-panel build/notification-session-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/notification-session-test
