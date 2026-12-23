include notifications.mk

.PHONY: session-clipboard-dnd-check session-clipboard-dnd-test
session-clipboard-dnd-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/clipboard.fsc
	$(COMPILE) --check src/session/xdnd.fsc
	$(COMPILE) --check src/session/supervisor.fsc

session-clipboard-dnd-test: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/app_clipboard_dnd" /app-tests --setenv USE_LOPIX_SESSION 1
session-clipboard-dnd-test: session-clipboard-dnd-check build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications
	$(PRIVATE) timeout 120 dbus-run-session -- python3 /app-tests/run_suite.py
