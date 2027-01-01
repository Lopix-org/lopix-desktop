include Makefile

.PHONY: xsettings-test
xsettings-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/xsettings" /gallery \
	--setenv GDK_BACKEND x11 --setenv GSETTINGS_BACKEND memory --setenv NO_AT_BRIDGE 1
xsettings-test: build/xsettings-test
	mkdir -p build/xsettings
	$(PRIVATE) timeout 25 dbus-run-session -- /build/xsettings-test

build/xsettings-test: tests/xsettings/run.fsc $(wildcard tests/xsettings/*.fsc) tests/integration/xlib.fsc mk/suites/services/xsettings.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
