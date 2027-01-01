include mk/suites/integration/ux-review.mk

# The menu of the free desktop in the real desktop.
DESKTOP_MENU_CASES := desktop-menu-mouse desktop-menu-keys desktop-menu-reader
.PHONY: desktop-menu-test $(DESKTOP_MENU_CASES)
desktop-menu-test: $(DESKTOP_MENU_CASES)

$(UX_BIN)/desktop-menu-test: tests/desktop_menu/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/desktop-menu.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(DESKTOP_MENU_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(DESKTOP_MENU_CASES): $(UX_DESKTOP) $(UX_BIN)/desktop-menu-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,desktop-menu-test $(patsubst desktop-menu-%,%,$@))
