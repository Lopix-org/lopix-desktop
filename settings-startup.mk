include settings-candidate.mk

# Both recursive observer runs use the same build directory under -B.
.NOTPARALLEL:

build/settings-startup: tests/settings_startup/run.fsc settings-startup.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

.PHONY: settings-startup settings-startup-public settings-startup-candidate
settings-startup: settings-startup-public settings-startup-candidate
settings-startup-candidate: build/lopix-settings-candidate
settings-startup-candidate: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/build/lopix-settings-candidate" /build/lopix-settings
settings-startup-public settings-startup-candidate: build/lopix-settings build/settings-startup
	$(PRIVATE) timeout 20 dbus-run-session -- /build/settings-startup
	$(MAKE) -f handler-editor.mk handler-editor-startup PRIVATE_EXTRA='$(PRIVATE_EXTRA)'
