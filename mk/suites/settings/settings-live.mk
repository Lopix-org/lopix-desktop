include Makefile
# The pages of Settings that show a service, each on its stand-in.
LIVE_PAGES := sound power network bluetooth effects date-region about access keyring startup inner
.PHONY: settings-live $(LIVE_PAGES:%=settings-live-%)
settings-live: $(LIVE_PAGES:%=settings-live-%)
build/settings-live-%: tests/settings_live/%.fsc tests/settings_live/stage.fsc $(wildcard tests/displays/page.fsc tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-live.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@
build/live-audio: tests/audio/stand_in.fsc mk/suites/settings/settings-live.mk $(LIB_INPUTS) | build
	$(COMPILE) --shared $< -o $@
build/live-player: tests/audio/player.fsc mk/suites/settings/settings-live.mk $(LIB_INPUTS) | build
	$(COMPILE) $< -o $@
$(LIVE_PAGES:%=settings-live-%): PRIVATE_EXTRA = --bind "$(CURDIR)/build/gallery-live-$*" /gallery \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GSETTINGS_BACKEND memory
$(LIVE_PAGES:%=settings-live-%): settings-live-%: build/settings-live-% build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/gallery-live-$*
	@$(PRIVATE) timeout 90 dbus-run-session -- /build/settings-live-$* $(LIVE_CASE)
settings-live-sound: build/live-audio build/live-player
settings-live-sound: private PRIVATE_EXTRA += --ro-bind "$(CURDIR)/build/live-audio" $(SOUND_LIBRARY) --ro-bind "$(CURDIR)/build/live-player" $(realpath /usr/bin/pw-play)
# powerd itself, with a stand-in for the lock screen beside it.
LIVE_POWER := $(addprefix build/live-page-power/,lopix-powerd lopix-locker logind upower modes)
build/live-page-power/lopix-powerd: $(POWER_DAEMON_INPUTS)
build/live-page-power/lopix-locker: tests/power_daemon/locker.fsc
build/live-page-power/logind: tests/power_inhibitors/fixture.fsc
build/live-page-power/upower: tests/battery/mock.fsc
build/live-page-power/modes: tests/power_profiles/fixture.fsc
$(LIVE_POWER): mk/suites/settings/settings-live.mk $(SHARED_INPUTS) | build
	mkdir -p $(@D)
	$(COMPILE) -I tests $(firstword $(filter tests/% %/power_daemon.fsc,$^)) -o $@
settings-live-power: $(LIVE_POWER)
build/settings-live-network: tests/settings_live/network_edits.fsc
LIVE_NETWORK := $(addprefix build/live-page-network/,service chooser nmcli)
build/live-page-network/service: tests/network_edit/scene.fsc tests/network_edit/fixture.fsc tests/network_ops/fixture.fsc
build/live-page-network/nmcli: tests/settings_live/nmcli.fsc
build/live-page-network/chooser: mk/suites/settings/settings-live.mk $(LIB_INPUTS) | build
	mkdir -p $(@D)
	$(COMPILE) $(PORTAL_FIXTURE) -o $@
$(filter-out %/chooser,$(LIVE_NETWORK)): mk/suites/settings/settings-live.mk $(LIB_INPUTS) | build
	mkdir -p $(@D)
	$(COMPILE) -I tests $(firstword $(filter tests/%,$^)) -o $@
settings-live-network: $(LIVE_NETWORK)
settings-live-network: private PRIVATE_EXTRA += --ro-bind "$(CURDIR)/build/live-page-network/nmcli" /usr/bin/nmcli
build/live-page-bluetooth/service: tests/bluetooth/fixture.fsc mk/suites/settings/settings-live.mk $(LIB_INPUTS) | build
	mkdir -p $(@D)
	$(BUILD_TEST)
build/settings-live-bluetooth: tests/live/harness.fsc tests/ux/hardware.fsc
settings-live-bluetooth: build/live-page-bluetooth/service
settings-live-bluetooth: private LIVE_CASE = shown
# The same page beside a taskbar without its status icons.
.PHONY: settings-live-bluetooth-hidden
settings-live: settings-live-bluetooth-hidden
settings-live-bluetooth-hidden: private PRIVATE_EXTRA = --bind "$(CURDIR)/build/gallery-live-bluetooth" /gallery \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GSETTINGS_BACKEND memory
settings-live-bluetooth-hidden: settings-live-bluetooth
	@$(PRIVATE) timeout 90 dbus-run-session -- /build/settings-live-bluetooth hidden
# A copy of the programs, where the test can put a compositor and take it away.
build/live-page-effects/composite: tests/session_effects/fake.fsc mk/suites/settings/settings-live.mk $(LIB_INPUTS) | build
	mkdir -p $(@D)
	$(BUILD_TEST)
settings-live-effects: build/live-page-effects/composite
settings-live-effects: private PRIVATE_EXTRA += --overlay-src "$(CURDIR)/build" --tmp-overlay /build
build/settings-live-date-region: tests/settings_live/cities.fsc $(addprefix src/shell/,desktop_host.fsc desktop_ctl.fsc status_widgets_ctl.fsc)
# The locales are made here, so that the test does not depend on those of the host.
LIVE_LOCALES := en_US en_GB de_DE ja_JP
build/live-page-date-region/clock: tests/settings_live/clock_service.fsc mk/suites/settings/settings-live.mk $(LIB_INPUTS) | build
	mkdir -p $(@D)
	$(BUILD_TEST)
build/live-page-date-region/locale/%.utf8/LC_TIME: mk/suites/settings/settings-live.mk | build
	mkdir -p build/live-page-date-region/locale
	localedef -i $* -f UTF-8 $(CURDIR)/$(@D)
settings-live-date-region: build/live-page-date-region/clock $(LIVE_LOCALES:%=build/live-page-date-region/locale/%.utf8/LC_TIME)
settings-live-date-region: private PRIVATE_EXTRA += --overlay-src /etc --tmp-overlay /etc --setenv LOCPATH /build/live-page-date-region/locale --setenv LANG en_US.UTF-8
# A computer that is made up, and what must not be in a report about it.
LIVE_COMPUTER := $(CURDIR)/tests/settings_live/computer
settings-live-about: build/live-page-network/chooser
settings-live-about: private PRIVATE_EXTRA += --hostname marisol-machine-0451 --ro-bind "$(LIVE_COMPUTER)/cpuinfo" /proc/cpuinfo \
	--ro-bind "$(LIVE_COMPUTER)/meminfo" /proc/meminfo --ro-bind "$(LIVE_COMPUTER)/drm" /sys/class/drm \
	--overlay-src /etc --tmp-overlay /etc --ro-bind "$(LIVE_COMPUTER)/os-release" /etc/os-release --tmpfs /etc/NetworkManager \
	--ro-bind "$(LIVE_COMPUTER)/orchard-wifi.nmconnection" /etc/NetworkManager/system-connections/orchard-wifi.nmconnection \
	$(foreach file,$(wildcard /usr/share/dbus-1/services/org.freedesktop.portal.Desktop.service),--ro-bind /dev/null $(file)) \
	--setenv USER marisol --setenv LOGNAME marisol --setenv LANG en_US.UTF-8
# Accessibility and Privacy, with stand-ins for Orca and an on-screen keyboard.
LIVE_ACCESS := $(addprefix build/live-page-access/,orca onboard)
$(LIVE_ACCESS): tests/accessibility/fake_reader.fsc mk/suites/settings/settings-live.mk $(LIB_INPUTS) | build
	mkdir -p $(@D)
	$(COMPILE) $< -o $@
settings-live-access: $(LIVE_ACCESS) build/lopix-finder build/lopix-recorder
settings-live-access: private PRIVATE_EXTRA += --ro-bind "$(CURDIR)/build/live-page-access" /tools
# Own folders for what starts at login, and two apps to choose from.
settings-live-startup: private PRIVATE_EXTRA += --setenv XDG_CONFIG_DIRS /tmp/xdg --setenv XDG_CONFIG_HOME /tmp/config \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/none
# A page within a page, the example of the review tool. Only here is it a part of Settings.
build/live-page-inner/lopix-settings: $(SETTINGS_ENTRY) tests/settings_inner/network_page.fsc $(SETTINGS_INPUTS) mk/suites/settings/settings-live.mk | build
	mkdir -p $(@D)
	$(COMPILE) --overlay src/settings/modules/network_page.fsc tests/settings_inner/network_page.fsc $< -o $@
settings-live-inner: build/live-page-inner/lopix-settings
settings-live-inner: private PRIVATE_EXTRA += --ro-bind "$(CURDIR)/build/live-page-inner/lopix-settings" /build/lopix-settings
