include settings-candidate.mk

RECOVERY_CASES := $(foreach mode,keys removal,$(addprefix recovery-$(mode)-,graphite silver compact off))
ADDVOICE_CASES := recovery-addvoice-graphite recovery-addvoice-silver recovery-addvoice-compact
.PHONY: settings-action-recovery recovery-addvoice $(ADDVOICE_CASES) $(RECOVERY_CASES)
recovery-addvoice: $(ADDVOICE_CASES)
settings-action-recovery: $(RECOVERY_CASES) recovery-addvoice
RECOVERY_SOURCES := $(wildcard tests/settings_action_recovery/*.fsc tests/workspace_editor/*.fsc tests/shortcuts/*.fsc tests/settings_collection_parity/ui.fsc tests/settings_collection_parity/binding_row.fsc tests/settings_collection_parity/owned.fsc tests/settings_frame_access/reader.fsc)
build/action-recovery: tests/workspace_editor/run.fsc $(RECOVERY_SOURCES) settings-action-recovery.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests -I tests/shortcuts --overlay tests/workspace_editor/workspace_profile.fsc tests/settings_action_recovery/profile.fsc $< -o $@

$(RECOVERY_CASES) $(ADDVOICE_CASES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--setenv $(word 2,$(subst -, ,$@)) 1 --setenv $(word 3,$(subst -, ,$@)) 1
$(filter-out %-off,$(RECOVERY_CASES)) $(ADDVOICE_CASES): PRIVATE_EXTRA += \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(filter recovery-keys-%,$(RECOVERY_CASES)): PRIVATE_EXTRA += $(NATIVE_BIND)
$(RECOVERY_CASES) $(ADDVOICE_CASES): all build/lopix-settings-candidate build/lopix-shell build/action-recovery
	mkdir -p build/$@
	rm -f build/$@/orca.log
	$(PRIVATE) timeout 80 dbus-run-session -- /build/action-recovery $(if $(filter %-compact,$@),compact)

.PHONY: recovery-owner-keys recovery-owner-removal recovery-owner-name
settings-action-recovery: recovery-owner-keys recovery-owner-removal recovery-owner-name
build/recovery-owner: tests/settings_action_recovery/owner.fsc $(RECOVERY_SOURCES) settings-action-recovery.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@
recovery-owner-keys recovery-owner-removal recovery-owner-name: PRIVATE_EXTRA = --setenv $(word 3,$(subst -, ,$@)) 1
recovery-owner-keys: PRIVATE_EXTRA += $(NATIVE_BIND)
recovery-owner-keys recovery-owner-removal recovery-owner-name: all build/lopix-settings-candidate build/lopix-shell build/recovery-owner
	$(PRIVATE) timeout 45 dbus-run-session -- /build/recovery-owner

.PHONY: recovery-replies
settings-action-recovery: recovery-replies
build/recovery-replies: tests/settings_action_recovery/replies.fsc $(wildcard src/settings/*.fsc) settings-action-recovery.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
recovery-replies: build/recovery-replies
	$(PRIVATE) timeout 15 dbus-run-session -- /build/recovery-replies
