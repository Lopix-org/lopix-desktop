include mk/suites/integration/ux-review.mk

# bar-edges
# The taskbar on every edge of the real desktop, moved with its own menu.
# SCALE=200 and THEME=silver work too. PICTURES=1 keeps a picture of every popup.
BAR_EDGES := $(addprefix bar-edges-,first second length)
.PHONY: bar-edges-test $(BAR_EDGES)
bar-edges-test: $(BAR_EDGES)

$(UX_BIN)/bar-edges-test: tests/bar_edges/run.fsc tests/tray_icons/apps.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(BAR_EDGES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin \
	--ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out \
	--ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" $(SOUND_LIBRARY) \
	--setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE) $(if $(PICTURES),--setenv PICTURES 1)
$(BAR_EDGES): $(UX_DESKTOP) $(UX_BIN)/bar-edges-test $(UX_BIN)/tray-app
	mkdir -p build/$@
	rm -f build/$@/*.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,bar-edges-test $(patsubst bar-edges-%,%,$@))

# calendar
# The calendar in the real desktop, with real keys, clicks and a screen reader.
# The dates and time zones without a screen are in status-widgets,
# status-widgets-ctl and desktop-host.
CALENDAR_CASES := $(addprefix calendar-,mouse keys reader edges-top edges-left edges-right time week many away)
NOTES_CASES := $(addprefix calendar-notes-,mouse keys live quiet hundred)
.PHONY: calendar-check calendar-test $(CALENDAR_CASES) $(NOTES_CASES)
calendar-test: calendar-check $(CALENDAR_CASES) $(NOTES_CASES)
calendar-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/calendar_view.fsc
	$(COMPILE) --check src/shell/calendar_panel.fsc
	$(COMPILE) -I tests --check tests/calendar/run.fsc
	$(COMPILE) -I tests --check tests/calendar/notes.fsc

CALENDAR_PARTS := tests/calendar/panel.fsc tests/ux/notes.fsc src/notifications/wire.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc)
$(UX_BIN)/calendar-run $(UX_BIN)/calendar-notes: $(UX_BIN)/calendar-%: tests/calendar/%.fsc $(CALENDAR_PARTS) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(CALENDAR_CASES) $(NOTES_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(CALENDAR_CASES): $(UX_DESKTOP) $(UX_BIN)/calendar-run
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,calendar-run $(patsubst calendar-%,%,$@))
$(NOTES_CASES): $(UX_DESKTOP) $(UX_BIN)/calendar-notes
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,calendar-notes $(patsubst calendar-notes-%,%,$@))

# desktop-drag
# Files that are dragged between the desktop, its folders and other programs.
# The other side is a real GTK and a real Qt program.
DESKTOP_DRAG_CASES := $(addprefix desktop-drag-,folder place drive readonly full gtk qt large)
.PHONY: desktop-drag-test $(DESKTOP_DRAG_CASES)
desktop-drag-test: $(DESKTOP_DRAG_CASES)

$(UX_BIN)/desktop-drag-test: tests/desktop_drag/run.fsc tests/widget_boxes/folders.fsc tests/desktop_icons/home.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(DESKTOP_DRAG_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --ro-bind "$(CURDIR)/tests/desktop_drag" /peers
# A folder on a small drive of its own.
desktop-drag-full: private PRIVATE_EXTRA += --size 65536 --tmpfs /tmp/home/Desktop/Projects
desktop-drag-large: private PRIVATE_EXTRA += --setenv UX_SCALE 200 --setenv UX_THEME $(THEME)
$(DESKTOP_DRAG_CASES): $(UX_DESKTOP) $(UX_BIN)/desktop-drag-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,desktop-drag-test $(patsubst desktop-drag-%,%,$@))

# desktop-icon-menus
# The menus of the desktop icons, renaming, the trash and the clipboard.
DESKTOP_ICON_MENUS_CASES := $(addprefix desktop-icon-menus-,names trash clipboard readonly full desktop drive keyboard)
.PHONY: desktop-icon-menus-test $(DESKTOP_ICON_MENUS_CASES)
desktop-icon-menus-test: $(DESKTOP_ICON_MENUS_CASES)

$(UX_BIN)/desktop-icon-menus-test: tests/desktop_icon_menus/run.fsc tests/desktop_icons/home.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(DESKTOP_ICON_MENUS_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
# A small drive of its own for the Desktop folder.
desktop-icon-menus-full: private PRIVATE_EXTRA += --size 2097152 --tmpfs /tmp/home/Desktop
$(DESKTOP_ICON_MENUS_CASES): $(UX_DESKTOP) $(UX_BIN)/desktop-icon-menus-test $(UX_BIN)/desktop-icon-clip
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,desktop-icon-menus-test $(patsubst desktop-icon-menus-%,%,$@))

# desktop-icons
# The icons of the desktop in the real desktop.
DESKTOP_ICONS_CASES := desktop-icons-mouse desktop-icons-keys desktop-icons-places desktop-icons-drives desktop-icons-many desktop-icons-widget
.PHONY: desktop-icons-test $(DESKTOP_ICONS_CASES)
desktop-icons-test: $(DESKTOP_ICONS_CASES)

$(UX_BIN)/desktop-icons-test: tests/desktop_icons/run.fsc tests/desktop_icons/home.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(DESKTOP_ICONS_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(DESKTOP_ICONS_CASES): $(UX_DESKTOP) $(UX_BIN)/desktop-icons-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,desktop-icons-test $(patsubst desktop-icons-%,%,$@))

# desktop-menu
# The menu of the free desktop in the real desktop.
DESKTOP_MENU_CASES := desktop-menu-mouse desktop-menu-keys desktop-menu-reader
.PHONY: desktop-menu-test $(DESKTOP_MENU_CASES)
desktop-menu-test: $(DESKTOP_MENU_CASES)

$(UX_BIN)/desktop-menu-test: tests/desktop_menu/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(DESKTOP_MENU_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(DESKTOP_MENU_CASES): $(UX_DESKTOP) $(UX_BIN)/desktop-menu-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,desktop-menu-test $(patsubst desktop-menu-%,%,$@))

# device-notices
# The messages about drives and printers in the real desktop, with a stand-in
# drive service and print service. When there is one is in quick.mk
# (device_notices/rules).
DEVICE_CASES := device-notices-drives device-notices-printers
.PHONY: device-notices-check device-notices-test $(DEVICE_CASES)
device-notices-test: device-notices-check $(DEVICE_CASES)
device-notices-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/device_notices/run.fsc

$(UX_BIN)/device-notices: tests/device_notices/run.fsc tests/notice_popups/popups.fsc tests/calendar/panel.fsc tests/desktop_icons/home.fsc $(wildcard tests/ux/*.fsc) tests/settings_frame_access/reader.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

# A Shell that looks at the printers five times as often.
$(UX_BIN)/print_notice.fsc: src/shell/print_notice.fsc mk/suites/desktop/ux-review-checks.mk | $(UX_BIN)
	sed 's/^const SECOND = 1000000000$$/const SECOND = 200000000/' $< > $@
	! cmp -s $< $@
$(UX_BIN)/quick-printers-shell: $(UX_BIN)/print_notice.fsc src/shell/main.fsc $(SHELL_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS)
	$(SHELL_COMPILE) --overlay src/shell/print_notice.fsc $< src/shell/main.fsc -o $@

$(DEVICE_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --ro-bind "$(CURDIR)/$(UX_BIN)/quick-printers-shell" /opt/lopix/bin/lopix-shell --overlay-src /usr/bin --tmp-overlay /usr/bin --ro-bind "$(CURDIR)/$(UX_BIN)/fake-printers" /usr/bin/lpstat --ro-bind "$(CURDIR)/$(UX_BIN)/fake-printers" /usr/bin/cancel --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" $(SOUND_LIBRARY)
$(DEVICE_CASES): $(UX_BIN)/quick-printers-shell $(UX_DESKTOP) $(UX_BIN)/device-notices
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 60 dbus-run-session -- $(call UX_RUN,device-notices $(patsubst device-notices-%,%,$@))

# edit-launcher
# "Edit launcher…": the files without a screen, then the window in the real
# desktop with real keys, clicks, a screen reader and a stand-in file chooser.
EDIT_LAUNCHER_CASES := edit-launcher-change edit-launcher-refuse edit-launcher-icon
.PHONY: edit-launcher-test edit-launcher-file $(EDIT_LAUNCHER_CASES)
edit-launcher-test: edit-launcher-file $(EDIT_LAUNCHER_CASES)

$(UX_BIN)/edit-launcher-file: tests/edit_launcher/file.fsc src/shell/edit_launcher_file.fsc $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(UX_BIN)/edit-launcher-test: tests/edit_launcher/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

edit-launcher-file: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --setenv LANGUAGE de --setenv XDG_DATA_DIRS /tmp/data
edit-launcher-file: $(UX_BIN)/edit-launcher-file
	$(PRIVATE) timeout 60 /opt/ux/edit-launcher-file

$(EDIT_LAUNCHER_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(EDIT_LAUNCHER_CASES): $(UX_DESKTOP) $(UX_BIN)/edit-launcher-test $(UX_BIN)/portal-fixture
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,edit-launcher-test $(patsubst edit-launcher-%,%,$@))

# edit-mode
# Edit mode on the taskbars of the real desktop.
EDIT_MODE_CASES := edit-mode-keys edit-mode-cross edit-mode-use edit-mode-leave edit-mode-ways edit-mode-strip edit-mode-layouts edit-mode-options edit-mode-each edit-mode-sync edit-mode-plain edit-mode-displays edit-mode-desktop edit-mode-cells edit-mode-bars edit-mode-small edit-mode-large
.PHONY: edit-mode-test $(EDIT_MODE_CASES)
edit-mode-test: $(EDIT_MODE_CASES)

$(UX_BIN)/edit-mode-test: tests/edit_mode/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(EDIT_MODE_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(EDIT_MODE_CASES): $(UX_DESKTOP) $(UX_BIN)/edit-mode-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,edit-mode-test $(patsubst edit-mode-%,%,$@))

# pointer-feel
# What a hand does on the taskbar of a laptop, in the real desktop.
POINTER_FEEL_CASES := pointer-feel-clicks pointer-feel-previews pointer-feel-hover pointer-feel-covered pointer-feel-expand
.PHONY: pointer-feel-test $(POINTER_FEEL_CASES)
pointer-feel-test: $(POINTER_FEEL_CASES)

$(UX_BIN)/pointer-feel: tests/pointer_feel/run.fsc tests/settings_frame_access/reader.fsc tests/ux/sounds.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(POINTER_FEEL_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" $(SOUND_LIBRARY) --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
# Four times the pixels, as on a good laptop.
pointer-feel-hover: private PRIVATE_EXTRA += --setenv UX_SCALE 200
$(POINTER_FEEL_CASES): $(UX_DESKTOP) $(UX_BIN)/pointer-feel $(UX_BIN)/sound-player
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,pointer-feel $(patsubst pointer-feel-%,%,$@))

# space-buttons
# The desktop switcher on the taskbar in the real desktop.
SPACE_BUTTONS_CASES := space-buttons-mouse space-buttons-menu space-buttons-keys space-buttons-edges space-buttons-many
.PHONY: space-buttons-test $(SPACE_BUTTONS_CASES)
space-buttons-test: $(SPACE_BUTTONS_CASES)

$(UX_BIN)/space-buttons-test: tests/space_buttons/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(SPACE_BUTTONS_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(SPACE_BUTTONS_CASES): $(UX_DESKTOP) $(UX_BIN)/space-buttons-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,space-buttons-test $(patsubst space-buttons-%,%,$@))

# widget-boxes
# The widgets that open a box, in the real desktop. SCALE=200 and THEME=silver
# work too.
WIDGET_BOXES_CASES := widget-boxes-playing widget-boxes-load widget-boxes-weather widget-boxes-timer widget-boxes-battery widget-boxes-photo widget-boxes-own widget-boxes-notes widget-boxes-methods widget-boxes-folder widget-boxes-trash
.PHONY: widget-boxes-test $(WIDGET_BOXES_CASES)
widget-boxes-test: $(WIDGET_BOXES_CASES)

$(UX_BIN)/widget-boxes-test: tests/widget_boxes/run.fsc tests/widget_boxes/folders.fsc tests/desktop_icons/home.fsc src/shared/icon_places.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/ux/own_files.fsc tests/ux/weather_items.fsc tests/ux/note_files.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

# The pretended IBus of the kit, on a bus of its own.
$(UX_BIN)/fake-ibus: mk/suites/desktop/ux-review-checks.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	git -C "$(LOPIX_LIBS_REPO)" show $(LOPIX_LIBS_REV):tests/methods/ibus.fsc > $@.fsc
	$(COMPILE) $@.fsc -o $@

$(WIDGET_BOXES_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin \
	--ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out \
	--ro-bind "$(CURDIR)/themes/index" /pictures --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE) $(UX_WEATHER)
$(WIDGET_BOXES_CASES): $(UX_DESKTOP) $(UX_BIN)/widget-boxes-test $(UX_BIN)/sound-player $(UX_BIN)/fake-ibus $(UX_BIN)/portal-fixture
	mkdir -p build/$@
	rm -f build/$@/*.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,widget-boxes-test $(patsubst widget-boxes-%,%,$@))
