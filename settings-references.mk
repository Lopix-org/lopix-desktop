include settings-theme-parity.mk
SCENES := candidate-graphite-48-100-opaque candidate-silver-36-125-cm parity-graphite-100
$(SCENES): PRIVATE_EXTRA += --dir /measure
build/candidate-observer build/parity-style-test: tests/settings_references/measure.fsc

.PHONY: settings-references settings-references-check
settings-references: $(SCENES)

settings-references settings-references-check: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/settings_references/approved" /approved \
	--ro-bind "$(CURDIR)/tests/settings_references/approved.sha256" /approved.sha256
settings-references settings-references-check: build/settings-reference-check
	$(PRIVATE) /build/settings-reference-check
	$(PRIVATE) env -C /approved sha256sum --strict --check /approved.sha256

build/settings-reference-check: tests/settings_references/check.fsc $(SHARED_INPUTS) settings-references.mk | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@
