include Makefile

.PHONY: theme-publish-check theme-publish-test
theme-publish-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/theme_publish/run.fsc
	$(COMPILE) --check src/session/app_appearance.fsc
	$(COMPILE) --check src/shared/xsettings.fsc
	$(COMPILE) --check src/shared/appearance_portal.fsc

# Without the icons of Lopix, which this computer may have installed.
LOPIX_ICONS := $(wildcard /usr/share/icons/Lopix)
theme-publish-test: PRIVATE_EXTRA = $(if $(LOPIX_ICONS),--tmpfs $(LOPIX_ICONS)) --setenv GDK_BACKEND x11 --setenv GSETTINGS_BACKEND memory --setenv NO_AT_BRIDGE 1 --setenv LOPIX_APPEARANCE_PORTAL 1
theme-publish-test: theme-publish-check build/lopix-session build/theme-publish-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/theme-publish-test

build/theme-publish-test: tests/theme_publish/run.fsc tests/integration/xlib.fsc src/session/app_appearance.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/theme-publish.mk | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
