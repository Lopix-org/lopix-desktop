include mk/suites/notifications/notifications.mk

$(call test-program,notification-dnd-test,notification_dnd/run,$(wildcard tests/notifications/*.fsc) $(wildcard src/session/*.fsc) $(NOTIFICATION_INPUTS) mk/suites/notifications/notification-dnd.mk)

.PHONY: notification-dnd-check notification-dnd-test
notification-dnd-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/notification_dnd/run.fsc
	$(COMPILE) --check src/session/main.fsc
	$(COMPILE) --check src/notifications/main.fsc
	$(COMPILE) --check src/session/launcher.fsc

notification-dnd-test: notification-dnd-check build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notification-dnd-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/notification-dnd-test
