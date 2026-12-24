include ux-review.mk

# The menus of the desktop icons, renaming, the trash and the clipboard.
DESKTOP_ICON_MENUS_CASES := $(addprefix desktop-icon-menus-,names trash clipboard readonly full desktop drive keyboard)
.PHONY: desktop-icon-menus-test $(DESKTOP_ICON_MENUS_CASES)
desktop-icon-menus-test: $(DESKTOP_ICON_MENUS_CASES)

$(UX_BIN)/desktop-icon-menus-test: tests/desktop_icon_menus/run.fsc tests/desktop_icons/home.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) desktop-icon-menus.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@
$(UX_BIN)/desktop-icon-clip: tests/desktop_icon_menus/clip.fsc desktop-icon-menus.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) $< -o $@

$(DESKTOP_ICON_MENUS_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
# A small drive of its own for the Desktop folder.
desktop-icon-menus-full: private PRIVATE_EXTRA += --size 2097152 --tmpfs /tmp/home/Desktop
$(DESKTOP_ICON_MENUS_CASES): $(UX_DESKTOP) $(UX_BIN)/desktop-icon-menus-test $(UX_BIN)/desktop-icon-clip
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,desktop-icon-menus-test $(patsubst desktop-icon-menus-%,%,$@))
