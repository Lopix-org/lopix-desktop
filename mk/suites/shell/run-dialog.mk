include mk/suites/desktop/desktop-keys.mk

# The Run dialog: the typed line without a screen, then the dialog in the real
# desktop with real keys, clicks and a screen reader.
RUN_CASES := run-dialog-keys run-dialog-fault run-dialog-targets run-dialog-mouse run-dialog-reader run-dialog-terminal run-dialog-windows run-dialog-start
.PHONY: run-dialog-check run-dialog-test run-dialog-command $(RUN_CASES)
run-dialog-test: run-dialog-check run-dialog-command $(RUN_CASES)
run-dialog-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/run_dialog/command.fsc
	$(COMPILE) -I tests --check tests/run_dialog/run.fsc

$(UX_BIN)/run-command: tests/run_dialog/command.fsc src/shell/run_command.fsc src/shell/catalog.fsc $(SHARED_INPUTS) mk/suites/shell/run-dialog.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(UX_BIN)/run-dialog: tests/run_dialog/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/shell/run-dialog.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

run-dialog-command: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux
run-dialog-command: $(UX_BIN)/run-command
	$(PRIVATE) timeout 60 dbus-run-session -- /opt/ux/run-command

$(RUN_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(KEYS_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(RUN_CASES): $(KEYS_STAGE)/.ready $(UX_BIN)/run-dialog
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,run-dialog $(patsubst run-dialog-%,%,$@))
