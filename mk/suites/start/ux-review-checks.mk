include mk/suites/integration/ux-review.mk

# start-app-menu
# The menus in Start in the real desktop. SCALE=200 and THEME=silver work too.
START_APP_MENU_CASES := start-app-menu-pins start-app-menu-kinds start-app-menu-keys start-app-menu-places start-app-menu-drives
.PHONY: start-app-menu-test $(START_APP_MENU_CASES)
start-app-menu-test: $(START_APP_MENU_CASES)

$(UX_BIN)/start-app-menu-test: tests/start_app_menu/run.fsc tests/desktop_icons/home.fsc src/shared/icon_places.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/start/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(START_APP_MENU_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(START_APP_MENU_CASES): $(UX_DESKTOP) $(UX_BIN)/start-app-menu-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,start-app-menu-test $(patsubst start-app-menu-%,%,$@))

# start-footer
# The footer of Start in the real desktop, with stand-ins for the login service
# and the lock screen. SCALE=200 and THEME=silver work too.
START_FOOTER_CASES := start-footer-ask start-footer-refuse start-footer-picture start-footer-hover
.PHONY: start-footer-test $(START_FOOTER_CASES)
start-footer-test: $(START_FOOTER_CASES)

$(UX_BIN)/start-footer-test: tests/start_footer/run.fsc tests/lock_screen/faces.fsc tests/lock_screen/support.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/start/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)
$(UX_BIN)/mock-locker: tests/lock_ctl/mock_locker.fsc mk/suites/start/ux-review-checks.mk $(LIVE_STAMP) $(LIB_INPUTS) | $(UX_BIN)
	$(COMPILE) $< -o $@

$(START_FOOTER_CASES): private PRIVATE_EXTRA = --uid 1000 --gid 1000 --tmpfs /opt/lopix/bin --ro-bind tests/lock_screen/etc/passwd /etc/passwd \
	--ro-bind "$(CURDIR)/$(LIVE_STAGE)" /opt/stage --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out \
	--setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE) --setenv LOCKER_MODE stay
$(START_FOOTER_CASES): $(UX_DESKTOP) $(UX_BIN)/start-footer-test $(UX_BIN)/mock-locker
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- bash -c 'cp /opt/stage/lopix-* /opt/lopix/bin && cp /opt/ux/mock-locker /opt/lopix/bin/lopix-locker && DBUS_SYSTEM_BUS_ADDRESS="$$DBUS_SESSION_BUS_ADDRESS" exec /opt/ux/start-footer-test $(patsubst start-footer-%,%,$@)'

# start-layout
# Start in the real desktop: what a user does in it, 200 apps, a long list, every edge
# of the screen and a small screen. SCALE=200 and THEME=silver work too. The
# pictures are in build/start-layout-CASE.
START_LAYOUT_CASES := $(addprefix start-layout-,use find files long edges small)
.PHONY: start-layout-test $(START_LAYOUT_CASES) start-layout-time
start-layout-test: $(START_LAYOUT_CASES)

$(UX_BIN)/start-layout-run: tests/start_layout/run.fsc tests/start_layout/files.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/start/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(START_LAYOUT_CASES) start-layout-time: private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE) $(if $(SHELL_BINARY),--ro-bind "$(SHELL_BINARY)" /opt/lopix/bin/lopix-shell)
$(START_LAYOUT_CASES) start-layout-time: $(UX_DESKTOP) $(UX_BIN)/start-layout-run $(UX_BIN)/desktop-icon-clip
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,start-layout-run $(patsubst start-layout-%,%,$@) $(if $(filter %-time,$@),$(APPS)))

# start-odd
# The rare cases of Start in the real desktop.
START_ODD_CASES := start-odd-move start-odd-out start-odd-pins start-odd-first start-odd-edges start-odd-options
.PHONY: start-odd-test $(START_ODD_CASES)
start-odd-test: $(START_ODD_CASES)

$(UX_BIN)/start-odd-test: tests/start_odd/run.fsc tests/settings_frame_access/reader.fsc tests/desktop_icons/home.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/start/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(START_ODD_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(START_ODD_CASES): $(UX_DESKTOP) $(UX_BIN)/start-odd-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,start-odd-test $(patsubst start-odd-%,%,$@))
