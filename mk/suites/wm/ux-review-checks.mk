include mk/suites/integration/ux-review.mk

# overview
# The Overview in the real desktop, with real keys and clicks and a screen reader.
.PHONY: overview-test overview-layout overview-keys overview-mouse
overview-test: overview-layout overview-keys overview-mouse

$(UX_BIN)/overview-run: tests/overview/run.fsc tests/overview/desk.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/wm/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

overview-layout: $(UX_BIN)/overview-run
	$< layout

overview-keys overview-mouse: private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_SCALE $(if $(filter overview-mouse,$@),200,100)
overview-keys overview-mouse: $(UX_DESKTOP) $(UX_BIN)/overview-run
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,overview-run $(patsubst overview-%,%,$@)) > build/$@/log 2>&1 || { tail -n 30 build/$@/log; exit 1; }
	@tail -n 1 build/$@/log

# switch
SWITCHER_CASES := switcher-keys switcher-many switcher-plain switcher-reader
.PHONY: switch-test switch-plain $(SWITCHER_CASES)
switch-test: switch-plain $(SWITCHER_CASES)
switch-plain: build/switch-test build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 35 dbus-run-session -- /build/switch-test $@

build/switch-test: tests/switch/run.fsc tests/shortcuts/product.fsc mk/suites/wm/ux-review-checks.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests/shortcuts --check $<
	$(COMPILE) -I tests/shortcuts $< -o $@

# The popup in the real desktop: keys and pointer, 1 to 40 windows with times
# and leaks, no compositor, screen reader. Screenshots go to build/<case>.
$(UX_BIN)/switcher-run: tests/switcher/run.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) tests/settings_frame_access/reader.fsc $(SHARED_INPUTS) mk/suites/wm/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(CHECKED_TEST)

SWITCHER_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(SWITCHER_CASES): private PRIVATE_EXTRA = $(SWITCHER_EXTRA)
switcher-plain: private PRIVATE_EXTRA = $(SWITCHER_EXTRA) --ro-bind /dev/null /opt/lopix/bin/lopix-composite
$(SWITCHER_CASES): $(UX_DESKTOP) $(UX_BIN)/switcher-run
	mkdir -p build/$@
	rm -f build/$@/*.png
	$(PRIVATE) timeout 60 dbus-run-session -- $(call UX_RUN,switcher-run $(patsubst switcher-%,%,$@))

# window-menu
# The menu of a window in the real desktop: by mouse, by keyboard, for windows
# with other wishes, for a screen reader, and with everything going away under
# it, after which nothing may stay grabbed.
MENU_CASES := window-menu-mouse window-menu-keys window-menu-apps window-menu-life window-menu-reader window-menu-monitors
.PHONY: window-menu-check window-menu-test $(MENU_CASES)
window-menu-test: window-menu-check $(MENU_CASES)
window-menu-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/window_menu/run.fsc

$(UX_BIN)/window-menu-run: tests/window_menu/run.fsc tests/window_menu/popups.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) tests/settings_frame_access/reader.fsc $(SHARED_INPUTS) mk/suites/wm/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(MENU_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(MENU_CASES): $(UX_DESKTOP) $(UX_BIN)/window-menu-run
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,window-menu-run $(patsubst window-menu-%,%,$@))
