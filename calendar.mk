include ux-review.mk

# The calendar in the real desktop, with real keys, clicks and a screen reader.
# The dates and time zones without a screen are in status-widgets,
# status-widgets-ctl and desktop-host.
CALENDAR_CASES := $(addprefix calendar-,mouse keys reader edges-top edges-left edges-right time week many away)
.PHONY: calendar-check calendar-test $(CALENDAR_CASES)
calendar-test: calendar-check $(CALENDAR_CASES)
calendar-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/calendar_view.fsc
	$(COMPILE) --check src/shell/calendar_panel.fsc
	$(COMPILE) -I tests --check tests/calendar/run.fsc

$(UX_BIN)/calendar-run: tests/calendar/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) calendar.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

$(CALENDAR_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(CALENDAR_CASES): $(UX_DESKTOP) $(UX_BIN)/calendar-run
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,calendar-run $(patsubst calendar-%,%,$@))
