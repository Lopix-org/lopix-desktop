include mk/suites/integration/ux-review.mk

# The icons of apps in the real desktop, with stand-in apps that have an icon.
# SCALE=200 and THEME=silver work too.
TRAY_ICONS_CASES := tray-icons-drag tray-icons-crowd tray-icons-reader tray-icons-old
.PHONY: tray-icons-test $(TRAY_ICONS_CASES)
tray-icons-test: $(TRAY_ICONS_CASES)

$(UX_BIN)/tray-icons-test: tests/tray_icons/run.fsc tests/tray_icons/apps.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/tray/tray-icons.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)
$(UX_BIN)/tray-old-app: tests/tray_icons/old_app.fsc tests/tray_shell/x11.fsc mk/suites/tray/tray-icons.mk $(LIVE_STAMP) $(LIB_INPUTS) | $(UX_BIN)
	$(BUILD_TEST)

$(TRAY_ICONS_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin \
	--ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out \
	--setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(TRAY_ICONS_CASES): $(UX_DESKTOP) $(UX_BIN)/tray-icons-test $(UX_BIN)/tray-app $(UX_BIN)/tray-old-app
	mkdir -p build/$@
	rm -f build/$@/*.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,tray-icons-test $(patsubst tray-icons-%,%,$@))
