include mk/suites/integration/ux-review.mk

# The icons of the desktop in the real desktop.
DESKTOP_ICONS_CASES := desktop-icons-mouse desktop-icons-keys desktop-icons-places desktop-icons-drives desktop-icons-many desktop-icons-widget
.PHONY: desktop-icons-test $(DESKTOP_ICONS_CASES)
desktop-icons-test: $(DESKTOP_ICONS_CASES)

$(UX_BIN)/desktop-icons-test: tests/desktop_icons/run.fsc tests/desktop_icons/home.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/desktop-icons.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(DESKTOP_ICONS_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(DESKTOP_ICONS_CASES): $(UX_DESKTOP) $(UX_BIN)/desktop-icons-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,desktop-icons-test $(patsubst desktop-icons-%,%,$@))
