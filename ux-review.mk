include live-session.mk

SCENE ?= start
THEME ?= graphite
SCALE ?= 100
# off, balanced or full, for a picture with other effects than a new account has.
EFFECTS ?=
# Optionally compare captures with a directory of reference images.
LOPIX_CONCEPT ?=
UX_OUT := build/ux
UX_BIN := build/ux-bin
UX_SCENES := $(patsubst tests/ux/%.fsc,%,$(filter-out tests/ux/app.fsc tests/ux/blue.fsc tests/ux/cards.fsc tests/ux/clock.fsc tests/ux/folders.fsc tests/ux/hardware.fsc tests/ux/hardware_check.fsc tests/ux/level.fsc tests/ux/moment.fsc tests/ux/named.fsc tests/ux/no_clock.fsc tests/ux/note_files.fsc tests/ux/notes.fsc tests/ux/own_files.fsc tests/ux/setup_files.fsc tests/ux/sounds.fsc tests/ux/stage.fsc tests/ux/stopped.fsc tests/ux/stress.fsc tests/ux/timers.fsc tests/ux/weather_items.fsc tests/ux/within.fsc tests/ux/zones_file.fsc,$(wildcard tests/ux/*.fsc)))
# Stand-in hardware, see tests/ux/hardware.fsc.
UX_SERVICES := $(addprefix $(UX_BIN)/,fake-network full-network fake-bluetooth fake-audio fake-battery fake-power-profiles fake-printers fake-drives fake-weather fake-dns)
UX_SUFFIX := $(if $(filter silver,$(THEME)),-silver)$(if $(filter 200,$(SCALE)),-200)$(addprefix -,$(EFFECTS))
UX_DESKTOP = $(addprefix $(LIVE_STAGE)/,lopix-wm lopix-session lopix-shell lopix-settings lopix-notifications lopix-powerd lopix-composite lopix-open-with lopix-screenshot lopix-screenshot-overlay lopix-recorder lopix-screen-share lopix-finder lopix-weather) build/live-logind $(UX_BIN)/ux-app $(UX_BIN)/clock.so $(UX_BIN)/moment.so $(UX_BIN)/no_clock.so $(UX_SERVICES)
UX_RUN = bash -c 'DBUS_SYSTEM_BUS_ADDRESS="$$DBUS_SESSION_BUS_ADDRESS" exec /opt/ux/$(1)'

# Programs that the live session tests do not need.
$(LIVE_STAGE)/lopix-weather: src/weather/main.fsc $(wildcard src/weather/*.fsc) VERSION $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@
# There is no network in a sandbox, so this answers in its place.
UX_WEATHER = --ro-bind "$(CURDIR)/$(UX_BIN)/fake-weather" /opt/lopix/bin/lopix-weather

$(LIVE_STAGE)/lopix-finder: src/finder/main.fsc $(wildcard src/finder/*.fsc) $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-open-with: src/shell/open_with/main.fsc $(wildcard src/shell/open_with/*.fsc) src/settings/apps.fsc src/settings/placement.fsc $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-screen-share: src/session/screen_share_cli.fsc $(wildcard src/session/screen_share*.fsc src/record/*.fsc) src/settings/placement.fsc $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-recorder: src/record/main.fsc $(wildcard src/record/*.fsc src/shell/capture/*.fsc) $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-safe: src/session/safe_question.fsc src/session/desktop_look.fsc $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@
$(UX_BIN)/safe-question: | $(LIVE_STAGE)/lopix-safe
$(UX_BIN)/settings-safe-mode: src/session/good_settings.fsc src/session/setup_files.fsc

$(LIVE_STAGE)/lopix-screenshot: src/shell/screenshot_tool.fsc
$(LIVE_STAGE)/lopix-screenshot-overlay: src/shell/screenshot_overlay.fsc
$(LIVE_STAGE)/lopix-screenshot $(LIVE_STAGE)/lopix-screenshot-overlay: $(wildcard src/shell/capture/*.fsc) src/settings/placement.fsc $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $(filter src/shell/screenshot_%.fsc,$^) -o $@

$(UX_BIN)/fake-network: tests/network/fixture.fsc
$(UX_BIN)/full-network: tests/network_edit/scene.fsc tests/network_edit/fixture.fsc tests/network_ops/fixture.fsc
$(UX_BIN)/fake-bluetooth: tests/bluetooth/fixture.fsc
$(UX_BIN)/fake-audio: tests/audio/stand_in.fsc
$(UX_BIN)/fake-audio: private COMPILE += --shared
$(UX_BIN)/fake-battery: tests/battery/mock.fsc
$(UX_BIN)/fake-printers: tests/customization/cups_fixture.fsc
$(UX_BIN)/fake-power-profiles: tests/power_profiles/fixture.fsc
$(UX_BIN)/fake-drives: tests/removable_media/fixture.fsc
$(UX_BIN)/fake-dns: tests/dns_settings/stand_in.fsc tests/network_ops/fixture.fsc $(SHARED_INPUTS)
$(UX_BIN)/fake-weather: tests/weather/stand_in.fsc $(SHARED_INPUTS)
$(UX_SERVICES): ux-review.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $(firstword $(filter tests/%,$^)) -o $@

.PHONY: ux-shot ux-review-test stress ux-words
# Every text that people see or hear. Fails on a word they should not have to know.
ux-words:
	@$(MAKE) --no-print-directory -f quick.mk build/quick/words/run
	@build/quick/words/run src list

# The recipe sets the shell variable out to the directory the pictures go to.
ux-shot ux-review-test: private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$$out" /out --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" $(SOUND_LIBRARY) --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE) --setenv UX_EFFECTS "$(EFFECTS)" $(UX_WEATHER)
# Two printers that are not real, for the page and the messages about them.
ifneq ($(filter $(SCENE),settings-printers printing-message),)
ux-shot: private PRIVATE_EXTRA += --overlay-src /usr/bin --tmp-overlay /usr/bin --ro-bind "$(CURDIR)/$(UX_BIN)/fake-printers" /usr/bin/lpstat --ro-bind "$(CURDIR)/$(UX_BIN)/fake-printers" /usr/bin/cancel --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" $(SOUND_LIBRARY)
endif

# Two real pictures for the frames.
ifeq ($(SCENE),photo-frame)
ux-shot: private PRIVATE_EXTRA += --ro-bind "$(CURDIR)/themes/index" /pictures
endif

# A server that can have a touchscreen, a tablet and a touchpad with swipes.
ifeq ($(SCENE),settings-touchscreen)
SERVER = build/touch-server
ux-shot: build/touch-server
endif
$(UX_BIN)/settings-touchscreen: private COMPILE += -I tests/shortcuts
$(UX_BIN)/settings-touchscreen: tests/ux/named.fsc tests/displays/page.fsc tests/settings_collection_parity/ui.fsc tests/settings_frame_access/reader.fsc
# The example of a page within a page. Only here is it a part of Settings.
UX_INNER := network-edit-narrow
ifneq ($(filter $(UX_INNER),$(SCENE)),)
ux-shot: $(UX_BIN)/inner-settings
ux-shot: private PRIVATE_EXTRA += --ro-bind "$(CURDIR)/$(UX_BIN)/inner-settings" /opt/lopix/bin/lopix-settings
endif
$(UX_BIN)/inner-settings: $(SETTINGS_ENTRY) tests/settings_inner/network_page.fsc $(SETTINGS_INPUTS) ux-review.mk $(LIVE_STAMP) $(LIB_INPUTS) | $(UX_BIN)
	$(COMPILE) --overlay src/settings/modules/network_page.fsc tests/settings_inner/network_page.fsc $< -o $@
# These are of the Network page itself.
UX_NETWORK := network-edit-list network-edit-list-narrow network-edit-basic network-edit-basic-narrow \
	network-edit-keep network-edit-keep-failed network-edit-keep-narrow \
	network-edit-general network-edit-wifi network-edit-ipv4 network-edit-ipv6 network-edit-route network-edit-wifi-narrow network-edit-ipv4-narrow \
	network-edit-list-dns network-edit-dns-all network-edit-dns network-edit-dns-servers network-edit-dns-bootstrap network-edit-dns-custom \
	network-edit-dns-narrow network-edit-dns-fault network-edit-dns-absent network-edit-dns-sign-in tray-network-dns dns-message \
	network-edit-security network-edit-security-narrow network-edit-vpn network-edit-vpn-narrow network-edit-peer
$(patsubst %,$(UX_BIN)/%,$(UX_INNER) $(UX_NETWORK)): tests/ux/within.fsc tests/ux/named.fsc tests/displays/page.fsc tests/settings_collection_parity/ui.fsc tests/settings_frame_access/reader.fsc
$(patsubst %,$(UX_BIN)/%,$(UX_INNER) $(UX_NETWORK)): private COMPILE += -I tests/shortcuts
# Something that can lock the screen, or powerd offers neither that nor sleep.
ifeq ($(SCENE),settings-power)
ux-shot: $(UX_BIN)/fake-locker
ux-shot: private PRIVATE_EXTRA += --overlay-src "$(CURDIR)/$(LIVE_STAGE)" --tmp-overlay /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)/fake-locker" /opt/lopix/bin/lopix-locker
endif
# The system's time service, and two languages that are installed.
ifneq ($(filter settings-date-region settings-cities settings-cities-add settings-cities-change,$(SCENE)),)
UX_LOCALES := $(addprefix $(UX_BIN)/locale/,en_US.utf8 en_GB.utf8)
ux-shot: $(UX_BIN)/fake-timedate $(UX_LOCALES:%=%/LC_TIME)
ux-shot: private PRIVATE_EXTRA += --setenv LOCPATH /opt/ux/locale
endif
$(UX_BIN)/fake-timedate: tests/settings_live/clock_service.fsc ux-review.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@
$(UX_BIN)/locale/%.utf8/LC_TIME: ux-review.mk | $(UX_BIN)
	mkdir -p $(UX_BIN)/locale
	localedef -i $* -f UTF-8 $(CURDIR)/$(@D)

$(UX_BIN)/fake-locker: tests/power_daemon/locker.fsc ux-review.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) $< -o $@

$(UX_BIN) $(UX_OUT):
	mkdir -p $@

$(UX_BIN)/ux-app: tests/ux/app.fsc tests/ux/blue.fsc ux-review.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) $< -o $@

$(UX_BIN)/clock.so $(UX_BIN)/moment.so $(UX_BIN)/no_clock.so: $(UX_BIN)/%.so: tests/ux/%.fsc ux-review.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) --shared $< -o $@

# What plays in the scenes of the Sound panel, see tests/ux/sounds.fsc.
$(UX_BIN)/sound-player: tests/mpris/player.fsc ux-review.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) $< -o $@
$(UX_BIN)/tray-sound $(UX_BIN)/tray-sound-output $(UX_BIN)/tray-power: tests/ux/sounds.fsc | $(UX_BIN)/sound-player
$(UX_BIN)/settings-sound: tests/ux/sounds.fsc
$(UX_BIN)/power-screen $(UX_BIN)/power-screen-unsaved: tests/power_screen/desk.fsc
$(UX_BIN)/now-playing $(UX_BIN)/edit-drag-in: tests/ux/sounds.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc | $(UX_BIN)/sound-player
$(UX_BIN)/desktop-widgets $(UX_BIN)/photo-frame-edit $(UX_BIN)/desktop-widgets-edit $(UX_BIN)/desktop-widgets-drag $(UX_BIN)/desktop-widgets-keys: tests/ux/cards.fsc tests/ux/sounds.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc | $(UX_BIN)/sound-player
$(addprefix $(UX_BIN)/,notes-cards notes-edit notes-box todo-box todo-side): tests/ux/note_files.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc
$(UX_BIN)/own-widgets $(UX_BIN)/own-widgets-edit: tests/ux/own_files.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc
$(UX_BIN)/folder $(UX_BIN)/folder-side $(UX_BIN)/folder-options $(UX_BIN)/trash-box: tests/ux/folders.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc
$(UX_BIN)/weather $(UX_BIN)/weather-side $(UX_BIN)/weather-options: tests/ux/weather_items.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc
$(UX_BIN)/system-load $(UX_BIN)/battery-levels $(UX_BIN)/photo-frame: tests/ux/named.fsc tests/settings_frame_access/reader.fsc
$(UX_BIN)/timer $(UX_BIN)/timer-side: tests/ux/timers.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc
$(UX_BIN)/desktop-icons $(UX_BIN)/desktop-icons-drive $(UX_BIN)/desktop-icons-menu $(UX_BIN)/desktop-icons-rename $(UX_BIN)/start-drives: tests/desktop_icons/home.fsc src/shared/icon_places.fsc

# The apps in the scene with their icons on the taskbar.
$(UX_BIN)/tray-app: tests/tray_icons/app.fsc tests/tray_icons/glyph.fsc ux-review.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@
$(addprefix $(UX_BIN)/review-,look break managers monitors more measure): $(wildcard tests/window_review/*.fsc)
$(UX_BIN)/drive-message: tests/desktop_icons/home.fsc src/shared/icon_places.fsc
$(UX_BIN)/start-drives: tests/ux/named.fsc tests/settings_frame_access/reader.fsc
$(UX_BIN)/tray-overflow $(UX_BIN)/taskbar-keys: tests/tray_icons/apps.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc | $(UX_BIN)/tray-app

# The file chooser that picks a file by itself.
$(UX_BIN)/portal-fixture: $(SHARED_INPUTS) ux-review.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) $(PORTAL_FIXTURE) -o $@
$(UX_BIN)/settings-setups $(UX_BIN)/settings-setup-import $(UX_BIN)/settings-setup-refused $(UX_BIN)/settings-setup-done: tests/ux/setup_files.fsc src/settings/ready_setups.fsc src/settings/setups.fsc | $(UX_BIN)/portal-fixture

# The app that copies in the scenes and tests of the clipboard history.
$(UX_BIN)/clipboard-owner: tests/clipboard_panel/owner.fsc ux-review.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) $< -o $@
$(UX_BIN)/clipboard $(UX_BIN)/clipboard-copies $(UX_BIN)/clipboard-off $(UX_BIN)/clipboard-empty $(UX_BIN)/emoji $(UX_BIN)/emoji-search: tests/clipboard_panel/desk.fsc | $(UX_BIN)/clipboard-owner $(UX_BIN)/clipboard-picture.py
$(UX_BIN)/clipboard-picture.py: tests/clipboard_panel/picture.py | $(UX_BIN)
	cp $< $@

$(UX_BIN)/%: tests/ux/%.fsc tests/window_menu/popups.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/ux/blue.fsc tests/ux/level.fsc tests/ux/notes.fsc tests/ux/zones_file.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) src/shared/workspaces.fsc ux-review.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

# One picture: build/ux/SCENE-real.png beside the concept in SCENE-compare.png.
ux-shot: $(if $(filter $(SCENE),$(UX_SCENES)),$(UX_DESKTOP) $(UX_BIN)/$(SCENE)) | $(UX_OUT)
	@test -n "$(SOUND_LIBRARY)" || { echo "ux-review: the stand-in for sound is mounted over libpulse.so.0, which is missing here"; exit 1; }
	@test -f "tests/ux/$(SCENE).fsc" && test -n "$(filter $(SCENE),$(UX_SCENES))" || { echo "ux-shot: scene '$(SCENE)' cannot be reached yet: there is no tests/ux/$(SCENE).fsc (scenes: $(UX_SCENES))"; exit 1; }
	@test "$(THEME)" = graphite || test "$(THEME)" = silver || { echo "ux-shot: THEME is graphite or silver"; exit 1; }
	@test "$(SCALE)" = 100 || test "$(SCALE)" = 200 || { echo "ux-shot: SCALE is 100 or 200"; exit 1; }
	@test -z "$(LOPIX_CONCEPT)" || test -d "$(LOPIX_CONCEPT)" || { echo "ux-shot: no concept pictures at $(LOPIX_CONCEPT); set LOPIX_CONCEPT"; exit 1; }
	rm -rf "$(UX_OUT)/.run-$(SCENE)$(UX_SUFFIX)" "$(UX_OUT)/$(SCENE)$(UX_SUFFIX)-real.png" "$(UX_OUT)/$(SCENE)$(UX_SUFFIX)-compare.png"
	mkdir "$(UX_OUT)/.run-$(SCENE)$(UX_SUFFIX)"
	out="$(CURDIR)/$(UX_OUT)/.run-$(SCENE)$(UX_SUFFIX)"; $(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,$(SCENE)) || { echo "ux-shot: $(SCENE) failed; the screen at that moment, if there was one, is $$out/failed.png"; exit 1; }
	mv "$(UX_OUT)/.run-$(SCENE)$(UX_SUFFIX)/$(SCENE)-real.png" "$(UX_OUT)/$(SCENE)$(UX_SUFFIX)-real.png"
	@if [ -z "$(LOPIX_CONCEPT)" ]; then echo "ux-shot: $(UX_OUT)/$(SCENE)$(UX_SUFFIX)-real.png"; exit 0; fi; \
	concept="$(LOPIX_CONCEPT)/$(SCENE).png"; \
	if [ "$(THEME)" = silver ]; then \
		if [ -f "$(LOPIX_CONCEPT)/silver-$(SCENE).png" ]; then concept="$(LOPIX_CONCEPT)/silver-$(SCENE).png"; \
		else echo "ux-shot: no Silver concept picture for $(SCENE); comparing with the Graphite one"; fi; fi; \
	test -f "$$concept" || { echo "ux-shot: missing reference image $$concept"; exit 1; }; \
	magick "$(UX_OUT)/$(SCENE)$(UX_SUFFIX)-real.png" "$$concept" -background '#ff00ff' +smush 8 -strip "$(UX_OUT)/$(SCENE)$(UX_SUFFIX)-compare.png" && \
	echo "ux-shot: $(UX_OUT)/$(SCENE)$(UX_SUFFIX)-compare.png (real left, concept right)"
	@why="$(UX_OUT)/.run-$(SCENE)$(UX_SUFFIX)/unreachable"; \
	test ! -f "$$why" || { echo "ux-shot: scene '$(SCENE)' cannot be reached yet: $$(cat "$$why")"; exit 1; }

# The stand-in hardware must read as pictured, and the same scene twice must
# give the same bytes. Needs no concept pictures.
ux-review-test: $(UX_DESKTOP) $(UX_BIN)/start $(UX_BIN)/hardware_check | $(UX_OUT)
	@test -n "$(SOUND_LIBRARY)" || { echo "ux-review: the stand-in for sound is mounted over libpulse.so.0, which is missing here"; exit 1; }
	@set -e; d=$$(mktemp -d "$(CURDIR)/$(UX_OUT)/.test.XXXXXX"); \
	out="$$d"; $(PRIVATE) timeout 30 dbus-run-session -- $(call UX_RUN,hardware_check); \
	for run in 1 2; do mkdir "$$d/$$run"; \
		out="$$d/$$run"; $(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,start) > "$$d/$$run.log" 2>&1 || { tail -n 30 "$$d/$$run.log"; exit 1; }; \
	done; \
	cmp "$$d/1/start-real.png" "$$d/2/start-real.png" || { cp "$$d/1/start-real.png" $(UX_OUT)/differ-1.png; cp "$$d/2/start-real.png" $(UX_OUT)/differ-2.png; echo "ux-review-test: two runs differ, see $(UX_OUT)/differ-*.png"; exit 1; }; \
	sha256sum < "$$d/1/start-real.png"; rm -rf "$$d"; \
	echo "ux-review-test passed: two runs of start are identical"

# make -f ux-review.mk stress SUITE=name [TARGET=name-test]
# The tree copies are removed when everything passed and kept otherwise.
TARGET ?= $(SUITE)-test
$(UX_BIN)/ux-stress: tests/ux/stress.fsc ux-review.mk | $(UX_BIN)
	$(FICSHC) -I $(FICSH_ROOT) $< -o $@

stress: $(UX_BIN)/ux-stress
	@test -n "$(SUITE)" || { echo "stress: say which suite, SUITE=name"; exit 2; }
	@logs=$$(mktemp -d "$${TMPDIR:-/tmp}/ux-stress.XXXXXX") && echo "stress: logs and copies in $$logs" && \
	env -u MAKEFLAGS -u MFLAGS -u MAKELEVEL FICSH_ROOT="$(abspath $(FICSH_ROOT))" LOPIX_LIBS_REPO="$(abspath $(LOPIX_LIBS_REPO))" \
		SERVER="$(abspath $(SERVER))" COMPOSITE="$(abspath $(COMPOSITE))" $(UX_BIN)/ux-stress "$(SUITE)" "$(TARGET)" "$(FLAGS)" "$$logs" && rm -rf "$$logs"/copy?
