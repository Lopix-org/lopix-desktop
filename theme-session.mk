SETTINGS_HOST = legacy
include Makefile

.PHONY: theme-session-test
theme-session-test: all build/theme-session-test
	$(PRIVATE) timeout 35 dbus-run-session -- /build/theme-session-test

build/theme-session-test: tests/theme_session/run.fsc tests/shortcuts/product.fsc tests/shortcuts/editor_test.fsc $(wildcard src/settings/*.fsc) $(SHARED_INPUTS) theme-session.mk | build
	$(COMPILE) -I tests/shortcuts --check $<
	$(COMPILE) -I tests/shortcuts $< -o $@
