include mk/suites/settings/settings-candidate.mk
SESSION_EDITOR ?= $(NATIVE_SETTINGS)
SESSION_CASES := settings-session-composite settings-session-integration settings-session-recovery
.PHONY: settings-session $(SESSION_CASES)
settings-session: $(SESSION_CASES)
$(SESSION_CASES): PRIVATE_EXTRA = \
    $(if $(filter-out build/lopix-settings,$(SESSION_EDITOR)),--ro-bind "$(abspath $(SESSION_EDITOR))" /build/lopix-settings) \
    $(if $(filter settings-session-composite,$@),--ro-bind "$(abspath $(COMPOSITE))" /composite) \
    --bind "$(CURDIR)/build/$@" /gallery
# The read-only build mount needs an existing bind destination on clean exports.
$(SESSION_CASES): build/lopix-settings $(SESSION_EDITOR) build/settings-session-test build/session-test build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 100 dbus-run-session -- /build/settings-session-test $(if $(filter settings-session-recovery,$@),recovery)
