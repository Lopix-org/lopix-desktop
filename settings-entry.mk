# The stock cases compare with the classic editor.
SETTINGS_HOST = legacy
include settings-candidate.mk
ENTRY_CASES := $(addprefix entry-stock-,graphite silver)
ENTRY := $(ENTRY_CASES)
.PHONY: settings-entry $(ENTRY)
settings-entry: $(ENTRY_CASES)

build/entry-observer: tests/settings_entry/observer.fsc $(wildcard tests/settings_entry/*.fsc tests/settings_flows/native.fsc tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc) settings-entry.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

$(ENTRY): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--setenv XDG_DATA_HOME /tmp/data
$(filter %silver,$(ENTRY)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(ENTRY): build/entry-observer build/lopix-settings-candidate all build/lopix-shell
	mkdir -p build/$@
	rm -f build/$@/native-failure.png
	$(PRIVATE) timeout 90 dbus-run-session -- /build/entry-observer
