include screenshot-tool.mk

SHOT_RUNS := $(addprefix screenshot-choices-,screens hands video large reader)
.PHONY: screenshot-overlay-check screenshot-overlay-drag screenshot-choices-test screenshot-overlay-test $(SHOT_RUNS)
build/lopix-screenshot-overlay: src/shell/screenshot_overlay.fsc src/shared/extended_shortcuts.fsc src/shared/shortcuts.fsc $(CAPTURE_INPUTS) src/settings/placement.fsc screenshot-overlay.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

build/screenshot-overlay-test: tests/screenshot_overlay/run.fsc src/shell/screenshot_overlay.fsc $(wildcard tests/integration/*.fsc) screenshot-overlay.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

build/screenshot-choices-test: tests/screenshot_overlay/choices.fsc tests/reader/reader.fsc $(wildcard tests/integration/*.fsc) screenshot-overlay.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests -I tests/reader $< -o $@

screenshot-overlay-check: build/lopix-recorder build/lopix-screenshot build/lopix-screenshot-overlay build/screenshot-overlay-test build/screenshot-choices-test
screenshot-overlay-drag: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
screenshot-overlay-drag: screenshot-overlay-check
	$(PRIVATE) timeout 45 dbus-run-session -- /build/screenshot-overlay-test
screenshot-choices-test: $(SHOT_RUNS)
$(SHOT_RUNS): screenshot-choices-%: screenshot-overlay-check
	$(PRIVATE) timeout 60 dbus-run-session -- /build/screenshot-choices-test $*
screenshot-overlay-test: screenshot-overlay-drag screenshot-choices-test
