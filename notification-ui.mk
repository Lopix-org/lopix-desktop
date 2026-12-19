include Makefile

.PHONY: notification-ui-check notification-ui-test notification-ui-gallery
notification-ui-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/notification_ui/run.fsc

build/notification-ui: tests/notification_ui/run.fsc $(wildcard src/shell/notices*.fsc) src/notifications/model.fsc $(SHARED_INPUTS) notification-ui.mk | build
	$(COMPILE) $< -o $@

notification-ui-test: notification-ui-gallery
notification-ui-gallery: PRIVATE_EXTRA = --bind "$(CURDIR)/build/notification-gallery" /gallery
notification-ui-gallery: notification-ui-check build/notification-ui
	mkdir -p build/notification-gallery
	$(PRIVATE) timeout 35 /build/notification-ui
