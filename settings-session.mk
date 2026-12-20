include settings-candidate.mk
SESSION_EDITOR ?= build/lopix-settings-candidate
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

# Only the editor input profile changes. Keep the same entry point and Session fixtures.
SESSION_PROFILE = -I tests --overlay tests/session/profile.fsc tests/settings_session/native.fsc
build/settings-session-test: tests/session/run.fsc $(wildcard tests/settings_session/*.fsc tests/session/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/workflows/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-session.mk | build
	$(COMPILE) $(SESSION_PROFILE) --check $<
	$(COMPILE) $(SESSION_PROFILE) $< -o $@
