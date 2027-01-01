include mk/suites/integration/ux-review.mk

# The desktop switcher on the taskbar in the real desktop.
SPACE_BUTTONS_CASES := space-buttons-mouse space-buttons-menu space-buttons-keys space-buttons-edges space-buttons-many
.PHONY: space-buttons-test $(SPACE_BUTTONS_CASES)
space-buttons-test: $(SPACE_BUTTONS_CASES)

$(UX_BIN)/space-buttons-test: tests/space_buttons/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/space-buttons.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(SPACE_BUTTONS_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(SPACE_BUTTONS_CASES): $(UX_DESKTOP) $(UX_BIN)/space-buttons-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,space-buttons-test $(patsubst space-buttons-%,%,$@))
