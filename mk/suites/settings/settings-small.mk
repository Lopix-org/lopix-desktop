include mk/suites/settings/settings-candidate.mk

build/small-observer: tests/settings_document_references/measure.fsc
SMALL_INPUTS := $(wildcard tests/settings_small/*.fsc tests/settings_flows/*.fsc tests/arch_routes/*.fsc \
    tests/integration/*.fsc tests/response/*.fsc tests/settings_decision/reader.fsc tests/settings_frame_access/reader.fsc \
    tests/workflows/driver.fsc tests/shortcuts/product.fsc src/session/*.fsc)
build/small-observer: tests/settings_small/run.fsc $(SMALL_INPUTS) $(SHARED_INPUTS) mk/suites/settings/settings-small.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

SMALL_SCENES := small-graphite-100-plain small-silver-100-cm small-graphite-125-cm small-silver-125-plain
.PHONY: settings-small $(SMALL_SCENES)
settings-small: $(SMALL_SCENES)
$(SMALL_SCENES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(SMALL_SCENES): build/lopix-settings-candidate build/small-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/small-observer $(subst -, ,$(patsubst small-%,%,$@))
