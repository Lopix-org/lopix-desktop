include mk/suites/integration/ux-review.mk

# The menus in Start in the real desktop. SCALE=200 and THEME=silver work too.
START_APP_MENU_CASES := start-app-menu-pins start-app-menu-kinds start-app-menu-keys start-app-menu-places start-app-menu-drives
.PHONY: start-app-menu-test $(START_APP_MENU_CASES)
start-app-menu-test: $(START_APP_MENU_CASES)

$(UX_BIN)/start-app-menu-test: tests/start_app_menu/run.fsc tests/desktop_icons/home.fsc src/shared/icon_places.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/start/start-app-menu.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(START_APP_MENU_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(START_APP_MENU_CASES): $(UX_DESKTOP) $(UX_BIN)/start-app-menu-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,start-app-menu-test $(patsubst start-app-menu-%,%,$@))
