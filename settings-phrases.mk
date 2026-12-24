# The classic editor. The shipped one has its own suites.
SETTINGS_HOST = legacy
include Makefile

PHRASE_INPUTS = $(wildcard tests/settings_phrases/*.fsc tests/arch_routes/* src/settings/*.fsc) \
	tests/shortcuts/product.fsc tests/workflows/driver.fsc tests/integration/xlib.fsc tests/integration/picture.fsc \
	$(SHELL_INPUTS) settings-phrases.mk
PHRASE_COMPILE = $(COMPILE) -I tests -I tests/shortcuts
.PHONY: settings-phrases settings-phrases-check
settings-phrases-check: $(LIB_INPUTS)
	$(PHRASE_COMPILE) --check tests/settings_phrases/run.fsc
build/settings-phrases: tests/settings_phrases/run.fsc $(PHRASE_INPUTS) | build
	$(PHRASE_COMPILE) $< -o $@

PHRASE_DIR = build/phrases-v1
settings-phrases: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite \
	--bind "$(CURDIR)/$(PHRASE_DIR)" /evidence
settings-phrases: settings-phrases-check all build/settings-phrases
	mkdir -p $(PHRASE_DIR)
	$(PRIVATE) timeout 180 dbus-run-session -- /build/settings-phrases graphite-100-opaque > $(PHRASE_DIR)/graphite-100-opaque.log
	$(PRIVATE) timeout 180 dbus-run-session -- /build/settings-phrases silver-100-cm > $(PHRASE_DIR)/silver-100-cm.log
	$(PRIVATE) timeout 180 dbus-run-session -- /build/settings-phrases graphite-125-cm > $(PHRASE_DIR)/graphite-125-cm.log
	$(PRIVATE) timeout 180 dbus-run-session -- /build/settings-phrases silver-125-opaque > $(PHRASE_DIR)/silver-125-opaque.log
