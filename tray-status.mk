include Makefile

TRAY_STATUS_SOURCES = $(wildcard tests/tray_status/*.fsc) tray-status.mk
TRAY_STATUS_GALLERY = build/tray-status
TRAY_STATUS_DEPS = build/lopix-wm build/lopix-shell \
	build/tray-status-sni-app build/tray-status-xembed-app \
	build/tray-status-menu-app build/tray-status-overflow \
	build/tray-status-mixed build/tray-status-geometry \
	build/tray-status-realize build/tray-status-safety \
	build/tray-status-hold-menu-app

build/tray-status-geometry: tests/tray_status/run.fsc $(TRAY_STATUS_SOURCES) \
	$(wildcard src/shell/tray_status_layout.fsc src/shell/tray_space.fsc) \
	$(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

build/tray-status-sni-app: tests/tray_shell/sni_app.fsc \
	tests/tray_shell/x11.fsc $(TRAY_STATUS_SOURCES) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-status-xembed-app: tests/tray_shell/xembed_app.fsc \
	tests/tray_shell/x11.fsc $(TRAY_STATUS_SOURCES) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-status-menu-app: tests/tray_interact/menu_app.fsc \
	tests/tray_interact/x11.fsc $(wildcard src/notifications/*.fsc) \
	$(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-status-hold-menu-app: tests/tray_status/hold_menu_app.fsc \
	tests/tray_interact/x11.fsc $(wildcard src/notifications/*.fsc) \
	$(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-status-overflow: tests/tray_status/overflow.fsc \
	tests/tray_interact/x11.fsc $(wildcard src/shell/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-status-mixed: tests/tray_status/mixed.fsc tests/tray_shell/x11.fsc \
	$(TRAY_STATUS_SOURCES) $(wildcard src/shell/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-status-realize: tests/tray_status/realize.fsc tests/tray_shell/x11.fsc \
	$(TRAY_STATUS_SOURCES) $(wildcard src/shell/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-status-safety: tests/tray_status/safety.fsc tests/tray_interact/x11.fsc \
	$(TRAY_STATUS_SOURCES) $(wildcard src/shell/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: tray-status tray-status-check tray-status-plain tray-status-composite \
	tray-status-overflow-foreground tray-status-realize tray-status-safety

tray-status-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/tray_status/run.fsc
	$(COMPILE) -I tests --check tests/tray_status/mixed.fsc
	$(COMPILE) -I tests --check tests/tray_status/overflow.fsc
	$(COMPILE) -I tests --check tests/tray_status/realize.fsc
	$(COMPILE) -I tests --check tests/tray_status/safety.fsc

tray-status-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/$(TRAY_STATUS_GALLERY)" /gallery
tray-status-plain: tray-status-check $(TRAY_STATUS_DEPS)
	mkdir -p $(TRAY_STATUS_GALLERY)
	$(PRIVATE) timeout 90 dbus-run-session -- /build/tray-status-mixed plain

tray-status-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/$(TRAY_STATUS_GALLERY)" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-status-composite: tray-status-check $(TRAY_STATUS_DEPS)
	mkdir -p $(TRAY_STATUS_GALLERY)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-status-mixed composite

tray-status-overflow-foreground: PRIVATE_EXTRA = --bind "$(CURDIR)/$(TRAY_STATUS_GALLERY)" /gallery
tray-status-overflow-foreground: tray-status-check $(TRAY_STATUS_DEPS)
	mkdir -p $(TRAY_STATUS_GALLERY)
	$(PRIVATE) timeout 60 dbus-run-session -- /build/tray-status-overflow

tray-status-realize: PRIVATE_EXTRA = --bind "$(CURDIR)/$(TRAY_STATUS_GALLERY)" /gallery
tray-status-realize: tray-status-check $(TRAY_STATUS_DEPS)
	mkdir -p $(TRAY_STATUS_GALLERY)
	$(PRIVATE) timeout 60 dbus-run-session -- /build/tray-status-realize

tray-status-safety: PRIVATE_EXTRA = --bind "$(CURDIR)/$(TRAY_STATUS_GALLERY)" /gallery
tray-status-safety: tray-status-check $(TRAY_STATUS_DEPS)
	mkdir -p $(TRAY_STATUS_GALLERY)
	$(PRIVATE) timeout 90 dbus-run-session -- /build/tray-status-safety

tray-status: tray-status-check $(TRAY_STATUS_DEPS)
	mkdir -p $(TRAY_STATUS_GALLERY)
	build/tray-status-geometry
	$(MAKE) -j1 -f tray-status.mk tray-status-plain tray-status-composite \
		tray-status-overflow-foreground tray-status-realize tray-status-safety
