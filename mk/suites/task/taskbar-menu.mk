include mk/suites/integration/ux-review.mk

# The menu of the taskbar in the real desktop.
TASKBAR_MENU_CASES := taskbar-menu-mouse taskbar-menu-widgets taskbar-menu-place taskbar-menu-hide taskbar-menu-start taskbar-menu-keys taskbar-menu-reader
.PHONY: taskbar-menu-test $(TASKBAR_MENU_CASES)
taskbar-menu-test: $(TASKBAR_MENU_CASES)

$(UX_BIN)/taskbar-menu-test: tests/taskbar_menu/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/task/taskbar-menu.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(TASKBAR_MENU_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(TASKBAR_MENU_CASES): $(UX_DESKTOP) $(UX_BIN)/taskbar-menu-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,taskbar-menu-test $(patsubst taskbar-menu-%,%,$@))
