include ux-review.mk

# "Edit launcher…": the files without a screen, then the window in the real
# desktop with real keys, clicks, a screen reader and a stand-in file chooser.
EDIT_LAUNCHER_CASES := edit-launcher-change edit-launcher-refuse edit-launcher-icon
.PHONY: edit-launcher-test edit-launcher-file $(EDIT_LAUNCHER_CASES)
edit-launcher-test: edit-launcher-file $(EDIT_LAUNCHER_CASES)

$(UX_BIN)/edit-launcher-file: tests/edit_launcher/file.fsc src/shell/edit_launcher_file.fsc $(SHARED_INPUTS) edit-launcher.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

$(UX_BIN)/edit-launcher-test: tests/edit_launcher/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) edit-launcher.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

$(UX_BIN)/portal-fixture: tests/portal_client/fixture.fsc $(SHARED_INPUTS) edit-launcher.mk | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

edit-launcher-file: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --setenv LANGUAGE de --setenv XDG_DATA_DIRS /tmp/data
edit-launcher-file: $(UX_BIN)/edit-launcher-file
	$(PRIVATE) timeout 60 /opt/ux/edit-launcher-file

$(EDIT_LAUNCHER_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(EDIT_LAUNCHER_CASES): $(UX_DESKTOP) $(UX_BIN)/edit-launcher-test $(UX_BIN)/portal-fixture
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,edit-launcher-test $(patsubst edit-launcher-%,%,$@))
