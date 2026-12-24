# The part that several Settings makefiles share: which Settings they test.
include Makefile

# Another Settings program can be tested in place of the built one.
NATIVE_SETTINGS ?= build/lopix-settings
NATIVE_BIND = $(if $(filter-out build/lopix-settings,$(NATIVE_SETTINGS)),--ro-bind "$(abspath $(NATIVE_SETTINGS))" /build/lopix-settings)

# The same program under the name that some observers start.
build/lopix-settings-candidate: build/lopix-settings
	cp $< $@
