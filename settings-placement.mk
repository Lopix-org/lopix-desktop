include Makefile

.PHONY: settings-placement
settings-placement: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/settings-placement" /gallery
settings-placement: build/place-policy build/place-client build/place-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/settings-placement
	$(PRIVATE) /build/place-policy
	$(PRIVATE) timeout 40 dbus-run-session -- /build/place-observer opaque graphite
	$(PRIVATE) timeout 40 dbus-run-session -- /build/place-observer opaque silver
	$(PRIVATE) timeout 40 dbus-run-session -- /build/place-observer composite graphite
	$(PRIVATE) timeout 40 dbus-run-session -- /build/place-observer composite silver
	$(PRIVATE) timeout 40 dbus-run-session -- /build/place-observer 800
	$(PRIVATE) timeout 40 dbus-run-session -- /build/place-observer 1024
	$(PRIVATE) timeout 40 dbus-run-session -- /build/place-observer 1366
	$(PRIVATE) timeout 40 dbus-run-session -- /build/place-observer 1920

build/place-%: tests/settings_placement/%.fsc $(wildcard tests/settings_placement/*.fsc tests/response/close.fsc tests/workflows/driver.fsc tests/integration/*.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-placement.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
