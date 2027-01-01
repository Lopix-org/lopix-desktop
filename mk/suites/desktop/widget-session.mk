include Makefile

.PHONY: widget-session-test
widget-session-test: build/lopix-session build/widget-session-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/widget-session-test

build/widget-session-test: tests/widget_session/run.fsc mk/suites/desktop/widget-session.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
