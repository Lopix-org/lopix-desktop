include Makefile

# The layout of one pop-up. Its look is in ux-review.mk, scene notification-popup.
.PHONY: notification-ui-check notification-ui-test
notification-ui-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/notification_ui/run.fsc

build/notification-ui: tests/notification_ui/run.fsc $(wildcard src/shell/notice_*.fsc) src/notifications/model.fsc $(SHARED_INPUTS) notification-ui.mk | build
	$(COMPILE) $< -o $@

notification-ui-test: notification-ui-check build/notification-ui
	$(PRIVATE) timeout 35 /build/notification-ui
