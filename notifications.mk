include Makefile

NOTIFICATION_INPUTS = $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) notifications.mk
build/lopix-notifications: src/notifications/main.fsc $(NOTIFICATION_INPUTS) | build
	$(COMPILE) $< -o $@
build/notifications-test: tests/notifications/run.fsc $(wildcard tests/notifications/*.fsc) $(NOTIFICATION_INPUTS) | build
	$(COMPILE) $< -o $@

.PHONY: notifications-check notifications-test
notifications-check: $(LIB_INPUTS)
	$(COMPILE) --check src/notifications/main.fsc
	$(COMPILE) --check tests/notifications/run.fsc
notifications-test: notifications-check build/lopix-notifications build/notifications-test
	$(PRIVATE) timeout 25 dbus-run-session -- /build/notifications-test
