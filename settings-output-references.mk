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
