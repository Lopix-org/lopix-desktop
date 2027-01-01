include mk/suites/notifications/notifications.mk

# One private session for each case, so that they can also run side by side.
PANEL_MODES = $(addprefix panel-modes-,edges sides uses focus keys voice tray monitors fullscreen handoff restart idle motion floating compositor)
.PHONY: panel-modes-test $(PANEL_MODES)
panel-modes-test: $(PANEL_MODES)
# Without the notifications the Shell has a few wakeups more every five seconds, and the
# counts of the cases idle and motion would hold them.
$(PANEL_MODES): build/panel-modes-run build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications
	$(PRIVATE) timeout 60 dbus-run-session -- /build/panel-modes-run $(patsubst panel-modes-%,%,$@)

build/panel-modes-run: tests/panel_modes/run.fsc tests/task_menu/xmenu.fsc $(wildcard tests/integration/*.fsc) tests/live/harness.fsc tests/access/reader.fsc mk/suites/desktop/panel-modes.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
