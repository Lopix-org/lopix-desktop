# Only the native overlay opens the private accessibility bus. Both builds
# resolve the shared gesture module and its observer imports.
DISPLAY_INPUTS := $(wildcard tests/displays/*.fsc tests/settings_display_parity/*.fsc tests/settings_frame_access/*.fsc) \
    tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc tests/settings_display_parity/access.mk
DISPLAY_COMPILE = $(COMPILE) -I tests -I tests/shortcuts
