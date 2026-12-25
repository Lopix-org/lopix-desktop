include ux-review.mk

# The pop-ups of notifications and the volume and brightness bar in the real
# desktop, with real keys, clicks and a screen reader.
POPUP_CASES := $(addprefix notice-popups-,menu page stack reply hold away private restart level edges-2 edges-3 edges-4)
.PHONY: notice-popups-check notice-popups-test $(POPUP_CASES)
notice-popups-test: notice-popups-check $(POPUP_CASES)
notice-popups-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/notice_popups/run.fsc

$(UX_BIN)/notice-popups: tests/notice_popups/run.fsc tests/notice_popups/popups.fsc tests/notice_popups/menus.fsc tests/ux/named.fsc tests/calendar/panel.fsc $(wildcard tests/ux/*.fsc) src/notifications/wire.fsc tests/settings_frame_access/reader.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) notice-popups.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

$(POPUP_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/pw-dump --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/wpctl
$(POPUP_CASES): $(UX_DESKTOP) $(UX_BIN)/notice-popups
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,notice-popups $(patsubst notice-popups-%,%,$@))
