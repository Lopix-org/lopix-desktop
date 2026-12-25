include Makefile

.PHONY: snap-keys snap-keys-plain
snap-keys: snap-keys-plain
snap-keys-plain calendar-plain: build/snap-keys-test build/lopix-wm build/lopix-session build/lopix-shell
	$(PRIVATE) timeout 40 dbus-run-session -- /build/snap-keys-test $@

build/snap-keys-test: tests/snap_keys/run.fsc $(wildcard tests/integration/*.fsc) snap-keys.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

.PHONY: snap-calendar calendar-plain
snap-calendar: calendar-plain
calendar-plain: PRIVATE_EXTRA += --setenv SNAP_CALENDAR 1 --setenv GDK_BACKEND x11 --setenv GTK_USE_PORTAL 0
