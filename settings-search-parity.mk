include settings-flows.mk

NATIVE_SETTINGS ?= build/lopix-settings-candidate
SEARCH_SCENES := search-graphite-plain search-silver-cm search-graphite-cm search-silver-plain
SEARCH_KEYS := $(addsuffix -keys,$(SEARCH_SCENES))
SEARCH_FLOWS := flow-routes flow-access flow-scroll $(FLOW_SCENES)
SEARCH_BIND = $(if $(filter-out build/lopix-settings,$(NATIVE_SETTINGS)),--ro-bind "$(abspath $(NATIVE_SETTINGS))" /build/lopix-settings)

.PHONY: settings-search-keys $(SEARCH_KEYS) settings-search-stock settings-search-native $(SEARCH_SCENES)
settings-search-stock:
	$(MAKE) -f settings-search.mk settings-search
	$(MAKE) -f settings-filter.mk settings-filter
	$(MAKE) -f settings-phrases.mk settings-phrases

settings-search-keys: $(SEARCH_KEYS)
settings-search-native: $(SEARCH_SCENES) $(SEARCH_FLOWS)
$(SEARCH_FLOWS): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite $(SEARCH_BIND) --bind "$(CURDIR)/build/$@" /gallery
$(SEARCH_FLOWS): $(NATIVE_SETTINGS)

build/parity-session: tests/settings_filter/session.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
build/search-parity: tests/settings_search_parity/run.fsc $(FLOW_INPUTS) $(wildcard tests/settings_collection_parity/ui.fsc tests/settings_search_parity/*.fsc) settings-search-parity.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

$(SEARCH_SCENES) $(SEARCH_KEYS): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite $(SEARCH_BIND) \
	--ro-bind "$(CURDIR)/build/parity-session" /build/lopix-session --bind "$(CURDIR)/build/$@" /gallery \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime
$(SEARCH_SCENES) $(SEARCH_KEYS): all build/lopix-shell $(NATIVE_SETTINGS) build/parity-session build/search-parity
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/search-parity $(subst -, ,$(patsubst search-%,%,$@))
