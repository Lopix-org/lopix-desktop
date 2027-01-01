include Makefile

.PHONY: theme-test
theme-test: build/lopix-session build/theme-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/theme-test

build/theme-test: tests/theme/run.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/theme.mk | build
	$(COMPILE) $< -o $@
