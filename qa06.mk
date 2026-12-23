include Makefile

.PHONY: qa06-check qa06-test
qa06-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/qa06/run.fsc
	$(COMPILE) --check src/shell/screenshot_tool.fsc
	$(COMPILE) --check tests/app_clipboard_dnd/manager.fsc

build/qa06-cm: tests/app_clipboard_dnd/manager.fsc src/session/clipboard.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-screenshot: src/shell/screenshot_tool.fsc src/shared/screenshot.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
build/qa06-run: tests/qa06/run.fsc src/shared/portal_client.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

qa06-test: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/session/lopix-portals.conf" /lopix-portals.conf
qa06-test: qa06-check build/qa06-cm build/lopix-screenshot build/qa06-run
	$(PRIVATE) timeout 90 dbus-run-session -- /build/qa06-run
