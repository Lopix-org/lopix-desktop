# The classic editor. The shipped one has its own suites.
SETTINGS_HOST = legacy
include Makefile

FILTER_INPUTS = $(wildcard src/settings/*.fsc) tests/workflows/driver.fsc tests/integration/xlib.fsc \
	tests/shortcuts/product.fsc tests/arch_routes/state.fsc settings-filter.mk $(SHARED_INPUTS)
FILTER_COMPILE = $(COMPILE) -I tests -I tests/shortcuts

.PHONY: settings-filter
build/settings-filter: tests/settings_filter/run.fsc $(FILTER_INPUTS) | build
	$(FILTER_COMPILE) --check $<
	$(FILTER_COMPILE) $< -o $@
build/filter-session: tests/settings_filter/session.fsc $(wildcard src/session/*.fsc) settings-filter.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

settings-filter: PRIVATE_EXTRA = --bind "$(CURDIR)/build/filter" /captures --ro-bind "$(CURDIR)/build/filter-session" /build/lopix-session \
	--ro-bind "$(abspath $(COMPOSITE))" /composite --setenv XDG_DATA_HOME /tmp/data \
	--setenv XDG_DATA_DIRS /tmp/share --dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime
settings-filter: all build/settings-filter build/filter-session
	mkdir -p build/filter/graphite-100 build/filter/silver-125-cm
	$(PRIVATE) timeout 60 dbus-run-session -- /build/settings-filter
	$(PRIVATE) timeout 60 dbus-run-session -- /build/settings-filter silver
