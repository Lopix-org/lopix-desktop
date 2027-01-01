include mk/suites/integration/ux-review.mk

# The footer of Start in the real desktop, with stand-ins for the login service
# and the lock screen. SCALE=200 and THEME=silver work too.
START_FOOTER_CASES := start-footer-ask start-footer-refuse start-footer-picture start-footer-hover
.PHONY: start-footer-test $(START_FOOTER_CASES)
start-footer-test: $(START_FOOTER_CASES)

$(UX_BIN)/start-footer-test: tests/start_footer/run.fsc tests/lock_screen/faces.fsc tests/lock_screen/support.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/start/start-footer.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)
$(UX_BIN)/mock-locker: tests/lock_ctl/mock_locker.fsc mk/suites/start/start-footer.mk $(LIVE_STAMP) $(LIB_INPUTS) | $(UX_BIN)
	$(COMPILE) $< -o $@

$(START_FOOTER_CASES): private PRIVATE_EXTRA = --uid 1000 --gid 1000 --tmpfs /opt/lopix/bin --ro-bind tests/lock_screen/etc/passwd /etc/passwd \
	--ro-bind "$(CURDIR)/$(LIVE_STAGE)" /opt/stage --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out \
	--setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE) --setenv LOCKER_MODE stay
$(START_FOOTER_CASES): $(UX_DESKTOP) $(UX_BIN)/start-footer-test $(UX_BIN)/mock-locker
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- bash -c 'cp /opt/stage/lopix-* /opt/lopix/bin && cp /opt/ux/mock-locker /opt/lopix/bin/lopix-locker && DBUS_SYSTEM_BUS_ADDRESS="$$DBUS_SESSION_BUS_ADDRESS" exec /opt/ux/start-footer-test $(patsubst start-footer-%,%,$@)'
