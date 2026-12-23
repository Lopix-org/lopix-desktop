# The shipped editor has its own sizes and is checked against them by
# settings-placement-parity.mk. This suite keeps the stock editor honest.
SETTINGS_HOST = legacy
include Makefile

.PHONY: placement placement-desktops
placement: placement-desktops
	$(PRIVATE) timeout 35 dbus-run-session -- /build/placement-test
	$(PRIVATE) timeout 35 dbus-run-session -- /build/placement-test high

placement-desktops: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
placement-desktops: build/placement-test build/lopix-settings build/lopix-session build/lopix-shell build/lopix-wm
	$(PRIVATE) timeout 35 dbus-run-session -- /build/placement-test desktops

build/placement-test: tests/placement/run.fsc $(wildcard tests/integration/*.fsc src/session/*.fsc) placement.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
