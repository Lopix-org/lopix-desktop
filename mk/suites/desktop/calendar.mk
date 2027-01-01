include mk/suites/integration/ux-review.mk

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
$(UX_BIN)/calendar-run $(UX_BIN)/calendar-notes: $(UX_BIN)/calendar-%: tests/calendar/%.fsc $(CALENDAR_PARTS) $(SHARED_INPUTS) mk/suites/desktop/calendar.mk $(LIVE_STAMP) | $(UX_BIN)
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
