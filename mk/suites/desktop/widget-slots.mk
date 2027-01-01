include Makefile

.PHONY: widget-slots-test
widget-slots-test: build/lopix-session build/widget-slots-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/widget-slots-test

build/widget-slots-test: tests/widget_slots/run.fsc $(wildcard tests/widget_slots/*.fsc) mk/suites/desktop/widget-slots.mk $(SHELL_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
