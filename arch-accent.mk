# This suite drives the classic editor.
SETTINGS_HOST = legacy
include Makefile

build/arch-accent: tests/arch_accent/run.fsc $(wildcard tests/arch_accent/*.fsc) tests/integration/xlib.fsc tests/integration/process.fsc $(SHARED_INPUTS) arch-accent.mk | build
	$(COMPILE) -I tests $< -o $@

.PHONY: arch-accent arch-accent-plain arch-accent-composite
arch-accent: arch-accent-plain arch-accent-composite
arch-accent-composite: ACCENT_CM = --ro-bind "$(abspath $(COMPOSITE))" /composite
arch-accent-plain arch-accent-composite: PRIVATE_EXTRA = $(ACCENT_CM) --bind "$(CURDIR)/build/$@" /gallery
arch-accent-plain arch-accent-composite: build/arch-accent build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/arch-accent $(patsubst arch-accent-%,%,$@)
