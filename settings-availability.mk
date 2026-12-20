include settings-candidate.mk

AVAILABILITY := $(foreach scheme,graphite silver,$(foreach scale,100 125,$(foreach style,standard compact contrast compactcontrast,\
                $(foreach mode,plain cm,availability-$(scheme)-$(scale)-$(style)-$(mode)))))
.PHONY: settings-availability $(AVAILABILITY)
settings-availability: $(AVAILABILITY)

build/availability-test: tests/settings_availability/run.fsc $(wildcard tests/settings_body/reader.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc tests/integration/*.fsc tests/response/*.fsc) $(SHARED_INPUTS) settings-availability.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

$(AVAILABILITY): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
$(filter %cm,$(AVAILABILITY)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(AVAILABILITY): build/availability-test build/lopix-settings-candidate build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/availability-test $(subst -, ,$(patsubst availability-%,%,$@))
