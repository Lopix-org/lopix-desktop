include settings-candidate.mk

.PHONY: settings-action-recovery
RECOVERY_SOURCES := $(wildcard tests/settings_action_recovery/*.fsc tests/shortcuts/*.fsc tests/integration/*.fsc tests/settings_collection_parity/ui.fsc tests/settings_frame_access/reader.fsc)

.PHONY: recovery-owner-keys
settings-action-recovery: recovery-owner-keys
build/recovery-owner: tests/settings_action_recovery/owner.fsc $(RECOVERY_SOURCES) settings-action-recovery.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@
recovery-owner-keys: PRIVATE_EXTRA = --setenv keys 1 $(NATIVE_BIND)
recovery-owner-keys: all build/lopix-settings-candidate build/lopix-shell build/recovery-owner
	$(PRIVATE) timeout 45 dbus-run-session -- /build/recovery-owner

.PHONY: recovery-replies
settings-action-recovery: recovery-replies
build/recovery-replies: tests/settings_action_recovery/replies.fsc $(wildcard src/settings/*.fsc) settings-action-recovery.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
recovery-replies: build/recovery-replies
	$(PRIVATE) timeout 15 dbus-run-session -- /build/recovery-replies
