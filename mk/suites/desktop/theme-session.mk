include Makefile

.PHONY: theme-session-test
theme-session-test: all build/theme-session-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/theme-session-test

build/theme-session-test: tests/theme_session/run.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/theme-session.mk | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
