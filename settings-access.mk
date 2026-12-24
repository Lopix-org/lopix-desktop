# The classic editor. The shipped one has its own suites.
SETTINGS_HOST = legacy
include Makefile

.PHONY: settings-access settings-access-composite
build/settings-reader: tests/settings_access/observer.fsc $(SHARED_INPUTS) settings-access.mk | build
	$(COMPILE) $< -o $@
build/settings-access: tests/settings_access/run.fsc tests/shortcuts/product.fsc $(SHARED_INPUTS) settings-access.mk | build
	$(COMPILE) -I tests/shortcuts $< -o $@
settings-access settings-access-composite: PRIVATE_EXTRA = --setenv SETTINGS_ACCESS_FIXTURE 1
settings-access-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
settings-access settings-access-composite: all build/lopix-shell build/settings-reader build/settings-access
	$(PRIVATE) timeout 40 dbus-run-session -- /build/settings-access
