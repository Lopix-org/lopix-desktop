include mk/suites/integration/ux-review.mk

# The previews of the apps on the taskbar in the real desktop.
TASKBAR_PREVIEW_CASES := taskbar-preview-app taskbar-preview-edges taskbar-preview-full taskbar-preview-handoff
.PHONY: taskbar-preview-test $(TASKBAR_PREVIEW_CASES)
taskbar-preview-test: $(TASKBAR_PREVIEW_CASES)

$(UX_BIN)/taskbar-preview-test: tests/taskbar_preview/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/task/taskbar-preview.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(UX_BIN)/preview-player: tests/mpris/player.fsc mk/suites/task/taskbar-preview.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(TASKBAR_PREVIEW_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
taskbar-preview-edges: private PRIVATE_EXTRA += --setenv UX_SCALE 200 --setenv UX_THEME silver
$(TASKBAR_PREVIEW_CASES): $(UX_DESKTOP) $(UX_BIN)/taskbar-preview-test $(UX_BIN)/preview-player
	mkdir -p build/$@
	rm -f build/$@/*.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,taskbar-preview-test $(patsubst taskbar-preview-%,%,$@))
