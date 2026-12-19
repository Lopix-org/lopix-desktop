include Makefile

.PHONY: snap-keys snap-keys-plain snap-keys-composite
snap-keys: snap-keys-plain snap-keys-composite
snap-keys-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
snap-keys-plain snap-keys-composite: build/snap-keys-test build/lopix-wm build/lopix-session build/lopix-shell
	$(PRIVATE) timeout 40 dbus-run-session -- /build/snap-keys-test $@

build/snap-keys-test: tests/snap_keys/run.fsc $(wildcard tests/integration/*.fsc) snap-keys.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
