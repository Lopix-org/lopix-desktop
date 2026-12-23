include Makefile

.PHONY: layout-test
layout-test: build/lopix-session build/layout-test
	$(PRIVATE) timeout 120 dbus-run-session -- /build/layout-test

build/layout-test: tests/layout/run.fsc $(wildcard tests/layout/*.fsc) tests/integration/old_layout.fsc src/shell/panel.fsc $(SHARED_INPUTS) layout.mk | build
	$(COMPILE) -I tests $< -o $@
