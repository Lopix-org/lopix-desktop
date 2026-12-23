include notifications.mk

BUS_INPUTS = $(wildcard src/shell/notice*.fsc tests/notification_bus/*.fsc tests/bus_hold/*.fsc) $(SESSION_NOTIFICATION_INPUTS) notification-bus.mk

build/notice-bus-panel: tests/notification_bus/panel.fsc $(BUS_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/notice-bus-test: tests/notification_bus/run.fsc $(BUS_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: notification-bus-check notification-bus-test
notification-bus-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/notification_bus/panel.fsc
	$(COMPILE) -I tests --check tests/notification_bus/run.fsc
notification-bus-test: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/build/notice-bus-panel" /build/lopix-shell
notification-bus-test: notification-bus-check build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/notice-bus-panel build/notice-bus-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/notice-bus-test
