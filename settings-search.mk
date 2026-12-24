# This suite drives the classic editor.
SETTINGS_HOST = legacy
include Makefile

SEARCH_INPUTS = $(wildcard tests/settings_search/*.fsc src/settings/*.fsc tests/arch_routes/*.fsc) \
    tests/workflows/driver.fsc tests/integration/xlib.fsc tests/shortcuts/product.fsc $(SHELL_INPUTS) settings-search.mk
SEARCH_COMPILE = $(COMPILE) -I tests -I tests/shortcuts
.PHONY: settings-search
build/settings-search: tests/settings_search/run.fsc $(SEARCH_INPUTS) | build
	$(SEARCH_COMPILE) --check $<
	$(SEARCH_COMPILE) $< -o $@
settings-search: PRIVATE_EXTRA = --bind "$(CURDIR)/build/search" /evidence
settings-search: all build/settings-search
	mkdir -p build/search
	$(PRIVATE) timeout 60 dbus-run-session -- /build/settings-search
