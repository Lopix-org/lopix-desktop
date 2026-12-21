include Makefile

TRAY_INTERACT_SOURCES = $(wildcard tests/tray_interact/*.fsc) tray-interact.mk
TRAY_INTERACT_GALLERY = build/tray-interact

build/tray-interact-menu-app: tests/tray_interact/menu_app.fsc $(TRAY_INTERACT_SOURCES) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-interact-controls: tests/tray_interact/controls.fsc $(TRAY_INTERACT_SOURCES) \
	$(wildcard src/shell/tray_*.fsc) $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-interact-test: tests/tray_interact/run.fsc $(TRAY_INTERACT_SOURCES) \
	$(wildcard src/shell/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

TRAY_INTERACT_DEPS = build/lopix-wm build/lopix-shell build/tray-interact-menu-app \
	build/tray-interact-controls build/tray-interact-test

.PHONY: tray-interact tray-interact-check tray-interact-controls \
	tray-interact-controls-plain tray-interact-controls-composite \
	tray-interact-plain tray-interact-composite

tray-interact-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/tray_interact/x11.fsc
	$(COMPILE) -I tests --check tests/tray_interact/panel_bridge.fsc
	$(COMPILE) -I tests --check tests/tray_interact/menu_app.fsc
	$(COMPILE) -I tests --check tests/tray_interact/controls.fsc
	$(COMPILE) -I tests --check tests/tray_interact/run.fsc

tray-interact-controls-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/$(TRAY_INTERACT_GALLERY)" /gallery
tray-interact-controls-plain: tray-interact-check $(TRAY_INTERACT_DEPS)
	mkdir -p $(TRAY_INTERACT_GALLERY)
	$(PRIVATE) timeout 60 dbus-run-session -- /build/tray-interact-controls overflow
	$(PRIVATE) timeout 90 dbus-run-session -- /build/tray-interact-controls menu plain

tray-interact-controls-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/$(TRAY_INTERACT_GALLERY)" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-interact-controls-composite: tray-interact-check $(TRAY_INTERACT_DEPS)
	mkdir -p $(TRAY_INTERACT_GALLERY)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-interact-controls menu composite

tray-interact-controls: tray-interact-controls-plain tray-interact-controls-composite

tray-interact-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/$(TRAY_INTERACT_GALLERY)" /gallery
tray-interact-plain: tray-interact-check $(TRAY_INTERACT_DEPS)
	mkdir -p $(TRAY_INTERACT_GALLERY)
	$(PRIVATE) timeout 150 dbus-run-session -- /build/tray-interact-test plain

tray-interact-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/$(TRAY_INTERACT_GALLERY)" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-interact-composite: tray-interact-check $(TRAY_INTERACT_DEPS)
	mkdir -p $(TRAY_INTERACT_GALLERY)
	$(PRIVATE) timeout 180 dbus-run-session -- /build/tray-interact-test composite

tray-interact:
	@$(MAKE) -j1 -k -f tray-interact.mk \
		tray-interact-controls tray-interact-plain tray-interact-composite
