include mk/suites/integration/ux-review.mk

# task-buttons
.PHONY: task-buttons-check task-buttons-test
$(call test-program,task-buttons-test,task_buttons/run,tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) mk/suites/task/ux-review-checks.mk)

task-buttons-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/task_buttons/run.fsc

# The whole desktop on two displays, as in ux-review.mk.
task-buttons-test: private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/task-buttons" /out --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" $(SOUND_LIBRARY)
task-buttons-test: $(UX_DESKTOP) build/task-buttons-test
	mkdir -p build/task-buttons
	$(PRIVATE) timeout 240 dbus-run-session -- bash -c 'DBUS_SYSTEM_BUS_ADDRESS="$$DBUS_SESSION_BUS_ADDRESS" exec /build/task-buttons-test'

# task-menu
# The menu of an app on the taskbar in the real desktop.
TASK_MENU_CASES := task-menu-app task-menu-windows task-menu-edges task-menu-large
.PHONY: task-menu-test $(TASK_MENU_CASES)
task-menu-test: $(TASK_MENU_CASES)

$(UX_BIN)/task-menu-test: tests/task_menu/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/task/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(TASK_MENU_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
task-menu-large: private PRIVATE_EXTRA += --setenv UX_SCALE 200 --setenv UX_THEME silver
$(TASK_MENU_CASES): $(UX_DESKTOP) $(UX_BIN)/task-menu-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,task-menu-test $(patsubst task-menu-%,%,$@))

# taskbar-menu
# The menu of the taskbar in the real desktop.
TASKBAR_MENU_CASES := taskbar-menu-mouse taskbar-menu-widgets taskbar-menu-place taskbar-menu-hide taskbar-menu-start taskbar-menu-keys taskbar-menu-reader
.PHONY: taskbar-menu-test $(TASKBAR_MENU_CASES)
taskbar-menu-test: $(TASKBAR_MENU_CASES)

$(UX_BIN)/taskbar-menu-test: tests/taskbar_menu/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/task/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(TASKBAR_MENU_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(TASKBAR_MENU_CASES): $(UX_DESKTOP) $(UX_BIN)/taskbar-menu-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,taskbar-menu-test $(patsubst taskbar-menu-%,%,$@))

# taskbar-preview
# The previews of the apps on the taskbar in the real desktop.
TASKBAR_PREVIEW_CASES := taskbar-preview-app taskbar-preview-edges taskbar-preview-full taskbar-preview-handoff
.PHONY: taskbar-preview-test $(TASKBAR_PREVIEW_CASES)
taskbar-preview-test: $(TASKBAR_PREVIEW_CASES)

$(UX_BIN)/taskbar-preview-test: tests/taskbar_preview/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/task/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(UX_BIN)/preview-player: tests/mpris/player.fsc mk/suites/task/ux-review-checks.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(TASKBAR_PREVIEW_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
taskbar-preview-edges: private PRIVATE_EXTRA += --setenv UX_SCALE 200 --setenv UX_THEME silver
$(TASKBAR_PREVIEW_CASES): $(UX_DESKTOP) $(UX_BIN)/taskbar-preview-test $(UX_BIN)/preview-player
	mkdir -p build/$@
	rm -f build/$@/*.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,taskbar-preview-test $(patsubst taskbar-preview-%,%,$@))
