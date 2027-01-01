include mk/suites/integration/ux-review.mk

# Edit mode on the taskbars of the real desktop.
EDIT_MODE_CASES := edit-mode-keys edit-mode-cross edit-mode-use edit-mode-leave edit-mode-ways edit-mode-strip edit-mode-layouts edit-mode-options edit-mode-each edit-mode-sync edit-mode-plain edit-mode-displays edit-mode-desktop edit-mode-cells edit-mode-bars edit-mode-small edit-mode-large
.PHONY: edit-mode-test $(EDIT_MODE_CASES)
edit-mode-test: $(EDIT_MODE_CASES)

$(UX_BIN)/edit-mode-test: tests/edit_mode/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/edit-mode.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(EDIT_MODE_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(EDIT_MODE_CASES): $(UX_DESKTOP) $(UX_BIN)/edit-mode-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,edit-mode-test $(patsubst edit-mode-%,%,$@))
