include Makefile

.PHONY: settings-members settings-members-plain settings-members-composite
settings-members: build/settings-members-unit settings-members-plain settings-members-composite
	$(PRIVATE) /build/settings-members-unit

settings-members-plain settings-members-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-gallery" /gallery
settings-members-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
settings-members-plain settings-members-composite: build/settings-members-live build/lopix-wm build/lopix-session build/lopix-shell
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 40 dbus-run-session -- /build/settings-members-live $@

build/settings-members-%: tests/settings_members/%.fsc src/settings/workspace_members.fsc mk/suites/settings/settings-members.mk $(wildcard tests/integration/*.fsc) tests/workflows/driver.fsc tests/settings_members/observer.fsc $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
