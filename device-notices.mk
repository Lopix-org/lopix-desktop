include ux-review.mk

# The messages about drives and printers in the real desktop, with a stand-in
# drive service and print service.
DEVICE_CASES := device-notices-drives device-notices-printers
.PHONY: device-notices-check device-notices-test $(DEVICE_CASES)
device-notices-test: device-notices-check $(DEVICE_CASES)
device-notices-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/device_notices/run.fsc

$(UX_BIN)/device-notices: tests/device_notices/run.fsc tests/notice_popups/popups.fsc tests/calendar/panel.fsc tests/desktop_icons/home.fsc $(wildcard tests/ux/*.fsc) tests/settings_frame_access/reader.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) device-notices.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

$(DEVICE_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --overlay-src /usr/bin --tmp-overlay /usr/bin --ro-bind "$(CURDIR)/$(UX_BIN)/fake-printers" /usr/bin/lpstat --ro-bind "$(CURDIR)/$(UX_BIN)/fake-printers" /usr/bin/cancel --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/pw-dump --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/wpctl
$(DEVICE_CASES): $(UX_DESKTOP) $(UX_BIN)/device-notices
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,device-notices $(patsubst device-notices-%,%,$@))
