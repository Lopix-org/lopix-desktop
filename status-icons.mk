include ux-review.mk

# The status icons, the clock and the show desktop strip in the real desktop.
STATUS_ICONS_CASES := status-icons-mouse status-icons-states status-icons-keys status-icons-edges status-icons-sound status-icons-network status-icons-bluetooth status-icons-power status-icons-menu status-icons-order status-icons-added status-icons-desktop
.PHONY: status-icons-test $(STATUS_ICONS_CASES)
status-icons-test: $(STATUS_ICONS_CASES)

$(UX_BIN)/status-icons-test: tests/status_icons/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/ux/sounds.fsc tests/ux/blue.fsc tests/clipboard_panel/desk.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) status-icons.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

$(STATUS_ICONS_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/pw-dump --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/wpctl --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(STATUS_ICONS_CASES): $(UX_DESKTOP) $(UX_BIN)/status-icons-test $(UX_BIN)/sound-player
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,status-icons-test $(patsubst status-icons-%,%,$@))
