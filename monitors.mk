include Makefile

.PHONY: monitors
monitors: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
monitors: build/monitor-test build/lopix-wm build/lopix-shell build/lopix-screenshot
	$(PRIVATE) timeout 45 dbus-run-session -- /build/monitor-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/monitor-test three

build/monitor-test: tests/monitors/run.fsc $(wildcard tests/integration/*.fsc) monitors.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
build/lopix-screenshot: src/shell/screenshot_tool.fsc src/shared/screenshot.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
