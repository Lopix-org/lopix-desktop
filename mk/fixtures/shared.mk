# Shared test outputs keep the same prerequisites regardless of the calling suite.
build/power-bus.conf: tests/power_inhibitors/bus.conf | build
	cp $< $@
build/lock-check: tests/lock_screen/check.fsc mk/fixtures/shared.mk $(BUILD_STAMP) | build
	$(COMPILE) $< -o $@
build/customization-cups-fixture: tests/customization/cups_fixture.fsc mk/fixtures/shared.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
build/tray-clock.so: tests/ux/clock.fsc mk/fixtures/shared.mk $(BUILD_STAMP) | build
	$(COMPILE) --shared $< -o $@

$(call test-program,battery-mock,battery/mock,mk/fixtures/shared.mk)
$(call test-program,bluetooth-fixture,bluetooth/fixture,mk/fixtures/shared.mk)
$(call test-program,power-profiles-fixture,power_profiles/fixture,mk/fixtures/shared.mk)

# Also used as helpers by quick.mk.
SHARED_HELPERS := backlight-mock mock-locker qn-fixture sl-fake-session tray-host-fixture tray-item-fixture tray-menu-fixture
$(call test-program,backlight-mock,backlight/mock,tests/backlight/login.fsc mk/fixtures/shared.mk)
$(call test-program,mock-locker,lock_ctl/mock_locker,mk/fixtures/shared.mk)
$(call test-program,qn-fixture,network/fixture,mk/fixtures/shared.mk)
$(call test-program,sl-fake-session,session_launcher/fake_session,mk/fixtures/shared.mk)
$(call test-program,tray-host-fixture,tray_host/fixture,$(NOTIFICATION_INPUTS) mk/fixtures/shared.mk)
$(call test-program,tray-item-fixture,tray_item/fixture,$(NOTIFICATION_INPUTS) mk/fixtures/shared.mk)
$(call test-program,tray-menu-fixture,tray_menu/fixture,$(NOTIFICATION_INPUTS) mk/fixtures/shared.mk)
