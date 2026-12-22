include Makefile

#  combined acceptance gate. Serial only: every step is a separate
# recursive $(MAKE) -j1 invocation of one existing private fragment, so a
# failing leaf aborts the gate immediately (no -k, no shared fragment
# inclusion, no conflicting PRIVATE_EXTRA assignments). FLAGS is passed
# explicitly to every sub-make; -B is applied only by the strict/full tiers.
# Run from a private git archive export, never a live checkout, with the
# environment described in Quick popover
# targets are deliberately excluded; only the painted Quick slot in the
# task-strip observers is covered.

.PHONY: shell-acceptance shell-acceptance-fast shell-acceptance-strict \
	shell-acceptance-full shell-acceptance-core shell-acceptance-core-full \
	shell-acceptance-composite shell-acceptance-general

# Each tier needs a fresh archive, its own build directory and a matching
# read-only server. Never run different tiers back to back in this tree.
ifeq ($(MODE),fast)
shell-acceptance: shell-acceptance-fast
else ifeq ($(MODE),strict)
shell-acceptance: shell-acceptance-strict
else ifeq ($(MODE),full)
shell-acceptance: shell-acceptance-full
else
shell-acceptance:
	$(error Choose MODE=fast, MODE=strict or MODE=full in a fresh archive)
endif

shell-acceptance-fast:
	$(MAKE) -j1 -f shell-acceptance.mk shell-acceptance-core FLAGS='-O2 --memory=fast'

shell-acceptance-strict:
	$(MAKE) -j1 -B -f shell-acceptance.mk shell-acceptance-core FLAGS='-O2 --memory=strict'
	$(MAKE) -j1 -B -f shell-acceptance.mk shell-acceptance-composite FLAGS='-O2 --memory=strict'

shell-acceptance-full:
	$(MAKE) -j1 -B -f shell-acceptance.mk shell-acceptance-core-full FLAGS='-O2 --memory=full --no-proof-elision -g1'

# Plain discriminating core: one leaf per surface family. Composite leaves
# live in shell-acceptance-composite and are added only by the strict tier.
shell-acceptance-core:
	$(MAKE) -j1 -f start-host.mk start-host FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-model.mk start-model FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-view.mk start-view FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-categories.mk start-categories FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-category-cue.mk start-category-cue-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-places.mk start-places FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-preferences.mk start-preferences FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-recent.mk start-recent FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-window-actions.mk start-window-actions-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-input.mk start-input-0-plain-session FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-input.mk start-input-0-plain-remap FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-input.mk start-input-0-plain-solo FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-input.mk start-input-0-plain-death FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-handoff.mk start-handoff FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-click.mk start-click-plain-burst FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-click.mk start-click-plain-release FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-public-qa.mk start-public-qa-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-missing-pin.mk start-missing-pin FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-map.mk start-map-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f Makefile shell-test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f settings-shell-parity.mk settings-shell-parity FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-groups.mk task-groups-test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-source.mk task-source-test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-filter.mk task-filter-test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-cache.mk task-cache FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-live.mk task-live FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-live.mk task-live-prefs FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-picker.mk task-picker-controls-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-picker-view.mk task-picker-view-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-picker-access.mk task-picker-access-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-preview.mk task-preview-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-actions.mk task-actions FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-strip-qa.mk task-strip-qa FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-strip-options-qa.mk task-strip-options-qa-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-strip-options.mk task-strip-options FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-strip-edit.mk task-strip-edit-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-icon-refresh.mk task-icon-refresh FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-preferences.mk task-preferences-test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-transients.mk task-transients FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-status.mk tray-status-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-shell.mk tray-shell-sni-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-shell.mk tray-shell-xembed-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-access.mk tray-access-public-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-popup.mk tray-popup-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-view.mk tray-view-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-interact.mk tray-interact-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-embed.mk tray-embed-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-menu.mk tray-menu FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-host.mk tray-host FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-live.mk tray-live FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-item.mk tray-item FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-space.mk tray-space FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-watch.mk tray-watch FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-dock.mk tray-dock-private FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f notifications.mk notifications-test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f notification-shell.mk notification-shell-test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f notification-windows.mk notification-windows-test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f notification-bus.mk notification-bus-test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f notification-ui.mk notification-ui-test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f status-qa.mk status-qa-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f workspaces.mk workspaces-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f workspace-shell.mk workspace-shell FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f workspace-session.mk workspace-session FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f panels.mk panels FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f panel-options.mk panel-options FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f shell-access.mk shell-access FLAGS='$(FLAGS)'

# Composite leaves, run only after the plain core passes in strict mode.
shell-acceptance-composite:
	$(MAKE) -j1 -f start-input.mk start-input-guarded FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-handoff.mk start-handoff-all FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-click.mk start-click-all FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-public-qa.mk start-public-qa FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-window-actions.mk start-window-actions-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-map.mk start-map-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-picker.mk task-picker-test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-picker-access.mk task-picker-access-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-preview.mk task-preview-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-actions.mk task-actions-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-strip-options-qa.mk task-strip-options-qa-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-strip-edit.mk task-strip-edit-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-status.mk tray-status-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-shell.mk tray-shell-sni-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-shell.mk tray-shell-xembed-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-access.mk tray-access-public-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-popup.mk tray-popup-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-view.mk tray-view-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-interact.mk tray-interact-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f notification-shell.mk notification-shell-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f notification-windows.mk notification-windows-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f status-qa.mk status-qa-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f workspaces.mk workspaces-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f workspace-shell.mk workspace-shell-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f panels.mk panels-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f shell-access.mk shell-access-composite FLAGS='$(FLAGS)'

# Reduced integrated live set for --memory=full; unit-only suites keep
# their own per-fragment matrix targets and are not repeated here.
shell-acceptance-core-full:
	$(MAKE) -j1 -f start-input.mk start-input-0-plain-session FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f start-public-qa.mk start-public-qa-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f settings-shell-parity.mk settings-shell-parity FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-picker.mk task-picker-controls-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f task-strip-qa.mk task-strip-qa FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f tray-status.mk tray-status-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f status-qa.mk status-qa-plain FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f workspaces.mk workspaces-plain FLAGS='$(FLAGS)'

# The seven general gates, serially, through the main Makefile. Run under
# flock /var/tmp/lopix-shell-review.fqPz6vYs/integration.lock; pass -B on
# the outer invocation for the forced strict run.
shell-acceptance-general:
	$(MAKE) -j1 -f Makefile check FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f Makefile test FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f Makefile integration FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f Makefile integration-composite FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f Makefile session-check FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f Makefile session-integration FLAGS='$(FLAGS)'
	$(MAKE) -j1 -f Makefile session-recovery FLAGS='$(FLAGS)'
