include Makefile

.PHONY: layout-test
layout-test: build/lopix-session build/layout-test
	$(PRIVATE) timeout 120 dbus-run-session -- /build/layout-test

$(call test-program,layout-test,layout/run,$(wildcard tests/layout/*.fsc) tests/integration/old_layout.fsc src/shell/panel.fsc mk/suites/desktop/layout.mk)
