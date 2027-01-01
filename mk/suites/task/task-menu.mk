include mk/suites/integration/ux-review.mk

# The menu of an app on the taskbar in the real desktop.
TASK_MENU_CASES := task-menu-app task-menu-windows task-menu-edges task-menu-large
.PHONY: task-menu-test $(TASK_MENU_CASES)
task-menu-test: $(TASK_MENU_CASES)

$(UX_BIN)/task-menu-test: tests/task_menu/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/task/task-menu.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(TASK_MENU_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
task-menu-large: private PRIVATE_EXTRA += --setenv UX_SCALE 200 --setenv UX_THEME silver
$(TASK_MENU_CASES): $(UX_DESKTOP) $(UX_BIN)/task-menu-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,task-menu-test $(patsubst task-menu-%,%,$@))
