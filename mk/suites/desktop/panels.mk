include Makefile

.PHONY: panels
panels: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
panels: build/panels-test build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 45 dbus-run-session -- /build/panels-test composite
	$(PRIVATE) timeout 45 dbus-run-session -- /build/panels-test nine

build/panels-test: tests/panels/run.fsc $(wildcard tests/integration/*.fsc) mk/suites/desktop/panels.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
