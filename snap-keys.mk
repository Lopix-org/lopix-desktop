include Makefile

.PHONY: snap-keys snap-keys-plain snap-keys-composite
snap-keys: snap-keys-plain snap-keys-composite
snap-keys-composite calendar-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
snap-keys-plain snap-keys-composite calendar-plain calendar-composite: build/snap-keys-test build/lopix-wm build/lopix-session build/lopix-shell
	$(PRIVATE) timeout 40 dbus-run-session -- /build/snap-keys-test $@

build/snap-keys-test: tests/snap_keys/run.fsc $(wildcard tests/integration/*.fsc) snap-keys.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

.PHONY: snap-calendar calendar-plain calendar-composite
snap-calendar: calendar-plain calendar-composite
calendar-plain calendar-composite: PRIVATE_EXTRA += --setenv SNAP_CALENDAR 1 --setenv GDK_BACKEND x11 --setenv GTK_USE_PORTAL 0
