include screenshot-tool.mk

.PHONY: screenshot-overlay-check screenshot-overlay-test
build/lopix-screenshot-overlay: src/shell/screenshot_overlay.fsc src/shared/extended_shortcuts.fsc src/shared/shortcuts.fsc $(CAPTURE_INPUTS) src/settings/placement.fsc screenshot-overlay.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

build/screenshot-overlay-test: tests/screenshot_overlay/run.fsc src/shell/screenshot_overlay.fsc $(wildcard tests/integration/*.fsc) screenshot-overlay.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

screenshot-overlay-check: build/lopix-screenshot build/lopix-screenshot-overlay build/screenshot-overlay-test
screenshot-overlay-test: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
screenshot-overlay-test: screenshot-overlay-check
	$(PRIVATE) timeout 45 dbus-run-session -- /build/screenshot-overlay-test
