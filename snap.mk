include Makefile

.PHONY: snap snap-plain snap-composite
snap: snap-plain snap-composite
snap-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
snap-plain snap-composite: build/snap-test build/lopix-wm
	$(PRIVATE) timeout 40 dbus-run-session -- /build/snap-test $@

build/snap-test: tests/snap/run.fsc $(wildcard tests/integration/*.fsc) snap.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
