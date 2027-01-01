include Makefile

TRAY_DOCK_SOURCES = $(wildcard tests/tray_dock/*.fsc) mk/suites/tray/tray-dock.mk
TRAY_DOCK_GALLERY = build/tray-dock
TRAY_DOCK_DEPS = build/lopix-wm build/lopix-shell build/tray-dock-app build/tray-dock-test

build/tray-dock-app: tests/tray_dock/app.fsc tests/tray_shell/x11.fsc \
	$(TRAY_DOCK_SOURCES) $(SHARED_INPUTS) | build
	$(BUILD_TEST)

build/tray-dock-test: tests/tray_dock/run.fsc tests/tray_dock/app.fsc \
	tests/tray_shell/x11.fsc $(TRAY_DOCK_SOURCES) $(wildcard src/shell/*.fsc) \
	$(SHARED_INPUTS) | build
	$(BUILD_TEST)

.PHONY: tray-dock-check tray-dock-private tray-dock

tray-dock-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/tray_shell/x11.fsc
	$(COMPILE) -I tests --check tests/tray_dock/app.fsc
	$(COMPILE) -I tests --check tests/tray_dock/run.fsc

tray-dock-private: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-dock" /gallery
tray-dock-private: tray-dock-check $(TRAY_DOCK_DEPS)
	mkdir -p $(TRAY_DOCK_GALLERY)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-dock-test

tray-dock:
	@$(MAKE) LOPIX_SERIAL=1 -k -f mk/suites/tray/tray-dock.mk tray-dock-check tray-dock-private
