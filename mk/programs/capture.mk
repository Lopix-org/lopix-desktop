PLACEMENT_INPUTS := src/settings/placement.fsc src/settings/display_edit.fsc src/settings/display_request.fsc \
	src/settings/monitors.fsc src/shell/loop_wait.fsc src/shell/platform.fsc $(SHARED_INPUTS) mk/programs/capture.mk
CAPTURE_INPUTS := $(wildcard src/shell/capture/*.fsc) $(PLACEMENT_INPUTS)
SCREENSHOT_INPUTS := src/shell/screenshot_tool.fsc $(CAPTURE_INPUTS)
OVERLAY_INPUTS := src/shell/screenshot_overlay.fsc $(CAPTURE_INPUTS)
RECORDER_INPUTS := src/record/main.fsc $(wildcard src/record/*.fsc) $(CAPTURE_INPUTS) $(NOTIFICATION_INPUTS)
SCREEN_SHARE_INPUTS := src/session/screen_share_cli.fsc src/session/bus_output.fsc \
	$(wildcard src/session/screen_share*.fsc) $(RECORDER_INPUTS)

build/lopix-screenshot: $(SCREENSHOT_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-screenshot-overlay: $(OVERLAY_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-screen-share: $(SCREEN_SHARE_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-recorder: $(RECORDER_INPUTS) | build
	$(COMPILE) $< -o $@
