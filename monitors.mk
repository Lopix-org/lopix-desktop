include Makefile

.PHONY: monitors
monitors: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
monitors: build/monitor-test build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 45 dbus-run-session -- /build/monitor-test

build/monitor-test: tests/monitors/run.fsc $(wildcard tests/integration/*.fsc) monitors.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
