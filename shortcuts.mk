SETTINGS_HOST = legacy
include Makefile

.PHONY: shortcuts-check shortcuts-test
shortcuts-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/shortcuts/run.fsc
build/shortcuts-test: tests/shortcuts/run.fsc $(wildcard tests/shortcuts/*.fsc src/settings/*.fsc) $(SHARED_INPUTS) shortcuts.mk | build
	$(COMPILE) $< -o $@
shortcuts-test: shortcuts-check build/shortcuts-test build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	$(PRIVATE) timeout 25 /build/shortcuts-test
	$(PRIVATE) timeout 35 dbus-run-session -- /build/shortcuts-test live
	$(PRIVATE) timeout 35 dbus-run-session -- /build/shortcuts-test live editor

.PHONY: shortcuts-gallery
shortcuts-gallery: PRIVATE_EXTRA = --bind "$(CURDIR)/build/shortcut-gallery" /gallery
shortcuts-gallery: build/shortcuts-test build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	mkdir -p build/shortcut-gallery
	$(PRIVATE) timeout 35 dbus-run-session -- /build/shortcuts-test live editor
