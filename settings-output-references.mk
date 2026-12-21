include Makefile
OUTPUT_REFS := tests/settings_output_references
OUTPUT_MEASURE := -f tests/settings_document_references/measure.mk

.PHONY: output-replay
output-replay:
	$(MAKE) -f settings-outputs-host.mk $(OUTPUT_MEASURE) SETTINGS_HOST=native \
		outputs-host-plain outputs-host-composite outputs-loss-plain outputs-loss-composite
	$(MAKE) -f settings-display-parity.mk $(OUTPUT_MEASURE) SETTINGS_HOST=native DISPLAY_EDITOR=build/lopix-settings native-position
	$(MAKE) -f settings-small.mk $(OUTPUT_MEASURE) SETTINGS_HOST=native build/lopix-settings small-graphite-125-cm small-silver-100-cm
	cmp build/lopix-settings build/lopix-settings-candidate

.NOTPARALLEL: settings-output-references
.PHONY: settings-output-references settings-output-references-check
settings-output-references: output-replay
settings-output-references settings-output-references-check: private PRIVATE_EXTRA = \
	--ro-bind "$(CURDIR)/$(OUTPUT_REFS)" /outputs
settings-output-references settings-output-references-check: build/settings-output-check
	$(PRIVATE) /build/settings-output-check
	$(PRIVATE) env -C /outputs sha256sum --strict --check manifests.sha256
	$(PRIVATE) env -C /outputs/approved sha256sum --strict --check /outputs/approved.sha256

build/settings-output-check: $(OUTPUT_REFS)/check.fsc $(OUTPUT_REFS)/rgb.fsc $(SHARED_INPUTS) settings-output-references.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
