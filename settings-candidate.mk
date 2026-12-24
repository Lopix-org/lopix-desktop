# The part that several Settings makefiles share: which Settings they test.
include Makefile

# Native observers exercise the actual public sibling by default. In a
# diagnosis build keep their separate native subject available.
NATIVE_SETTINGS ?= $(if $(filter legacy,$(SETTINGS_HOST)),build/lopix-settings-candidate,build/lopix-settings)
NATIVE_BIND = $(if $(filter-out build/lopix-settings,$(NATIVE_SETTINGS)),--ro-bind "$(abspath $(NATIVE_SETTINGS))" /build/lopix-settings)

build/lopix-settings-candidate: src/settings/candidate.fsc $(SETTINGS_INPUTS) settings-candidate.mk | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@
