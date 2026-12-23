include Makefile

.PHONY: app-clipboard-dnd-check app-clipboard-dnd-test
app-clipboard-dnd-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/app_clipboard_dnd/manager.fsc

build/app-clipboard-host: tests/app_clipboard_dnd/manager.fsc src/session/clipboard.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

app-clipboard-dnd-test: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/app_clipboard_dnd" /app-tests
app-clipboard-dnd-test: app-clipboard-dnd-check build/app-clipboard-host
	$(PRIVATE) timeout 120 python3 /app-tests/run_suite.py
