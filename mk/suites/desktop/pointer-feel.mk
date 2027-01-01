include mk/suites/integration/ux-review.mk

# What a hand does on the taskbar of a laptop, in the real desktop.
POINTER_FEEL_CASES := pointer-feel-clicks pointer-feel-previews pointer-feel-hover pointer-feel-covered pointer-feel-expand
.PHONY: pointer-feel-test $(POINTER_FEEL_CASES)
pointer-feel-test: $(POINTER_FEEL_CASES)

$(UX_BIN)/pointer-feel: tests/pointer_feel/run.fsc tests/settings_frame_access/reader.fsc tests/ux/sounds.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/pointer-feel.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(POINTER_FEEL_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" $(SOUND_LIBRARY) --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
# Four times the pixels, as on a good laptop.
pointer-feel-hover: private PRIVATE_EXTRA += --setenv UX_SCALE 200
$(POINTER_FEEL_CASES): $(UX_DESKTOP) $(UX_BIN)/pointer-feel $(UX_BIN)/sound-player
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,pointer-feel $(patsubst pointer-feel-%,%,$@))
