include Makefile

.PHONY: placement
placement: build/placement-test build/lopix-settings build/lopix-session build/lopix-shell build/lopix-wm
	$(PRIVATE) timeout 35 dbus-run-session -- /build/placement-test
	$(PRIVATE) timeout 35 dbus-run-session -- /build/placement-test high

build/placement-test: tests/placement/run.fsc $(wildcard tests/integration/*.fsc src/session/*.fsc) placement.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
