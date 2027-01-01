include mk/suites/integration/ux-review.mk

# The menu of a window in the real desktop: by mouse, by keyboard, for windows
# with other wishes, for a screen reader, and with everything going away under
# it, after which nothing may stay grabbed.
MENU_CASES := window-menu-mouse window-menu-keys window-menu-apps window-menu-life window-menu-reader window-menu-monitors
.PHONY: window-menu-check window-menu-test $(MENU_CASES)
window-menu-test: window-menu-check $(MENU_CASES)
window-menu-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/window_menu/run.fsc

$(UX_BIN)/window-menu-run: tests/window_menu/run.fsc tests/window_menu/popups.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) tests/settings_frame_access/reader.fsc $(SHARED_INPUTS) mk/suites/wm/window-menu.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(MENU_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(MENU_CASES): $(UX_DESKTOP) $(UX_BIN)/window-menu-run
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,window-menu-run $(patsubst window-menu-%,%,$@))
