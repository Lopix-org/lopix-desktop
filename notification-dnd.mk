include notifications.mk

build/notification-dnd-test: tests/notification_dnd/run.fsc $(wildcard tests/notifications/*.fsc) $(wildcard src/session/*.fsc) $(NOTIFICATION_INPUTS) notification-dnd.mk | build
	$(COMPILE) -I tests $< -o $@

.PHONY: notification-dnd-check notification-dnd-test
notification-dnd-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/notification_dnd/run.fsc
	$(COMPILE) --check src/session/main.fsc
	$(COMPILE) --check src/notifications/main.fsc
	$(COMPILE) --check src/session/launcher.fsc

notification-dnd-test: notification-dnd-check build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notification-dnd-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/notification-dnd-test
