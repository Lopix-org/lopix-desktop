include Makefile

TRAY_SHELL_SOURCES = $(wildcard tests/tray_shell/*.fsc) tray-shell.mk
TRAY_SHELL_GALLERY = build/tray-shell
TRAY_SHELL_DEPS = build/lopix-wm build/lopix-shell build/tray-sni-app \
	build/tray-xembed-app build/tray-plug-app build/tray-clock.so build/tray-shell-test

build/tray-sni-app: tests/tray_shell/sni_app.fsc $(TRAY_SHELL_SOURCES) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-xembed-app: tests/tray_shell/xembed_app.fsc tests/tray_shell/x11.fsc \
	$(TRAY_SHELL_SOURCES) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-plug-app: tests/tray_shell/plug_app.fsc tests/tray_shell/x11.fsc \
	$(TRAY_SHELL_SOURCES) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-clock.so: tests/ux/clock.fsc tray-shell.mk | build
	$(COMPILE) --shared $< -o $@

build/tray-shell-controls: tests/tray_shell/controls.fsc $(TRAY_SHELL_SOURCES) \
	$(wildcard src/shell/tray_*.fsc) $(wildcard src/notifications/*.fsc) \
	$(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/tray-shell-test: tests/tray_shell/run.fsc $(TRAY_SHELL_SOURCES) \
	$(wildcard src/shell/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

.PHONY: tray-shell tray-shell-check tray-shell-controls \
	tray-shell-sni-plain tray-shell-sni-composite \
	tray-shell-xembed-plain tray-shell-xembed-composite \
	tray-shell-crowd-plain tray-shell-crowd-composite

tray-shell-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/tray_shell/x11.fsc
	$(COMPILE) -I tests --check tests/tray_shell/sni_app.fsc
	$(COMPILE) -I tests --check tests/tray_shell/xembed_app.fsc
	$(COMPILE) -I tests --check tests/tray_shell/plug_app.fsc
	$(COMPILE) -I tests --check tests/tray_shell/controls.fsc
	$(COMPILE) -I tests --check tests/tray_shell/run.fsc

tray-shell-controls: tray-shell-check build/tray-shell-controls \
	build/tray-sni-app build/tray-xembed-app
	mkdir -p $(TRAY_SHELL_GALLERY)
	$(PRIVATE) timeout 45 dbus-run-session -- /build/tray-shell-controls sni
	$(PRIVATE) timeout 45 dbus-run-session -- /build/tray-shell-controls xembed

tray-shell-sni-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-shell" /gallery
tray-shell-sni-plain: tray-shell-check $(TRAY_SHELL_DEPS)
	mkdir -p $(TRAY_SHELL_GALLERY)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-shell-test plain sni

tray-shell-sni-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-shell" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-shell-sni-composite: tray-shell-check $(TRAY_SHELL_DEPS)
	mkdir -p $(TRAY_SHELL_GALLERY)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-shell-test composite sni

tray-shell-xembed-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-shell" /gallery
tray-shell-xembed-plain: tray-shell-check $(TRAY_SHELL_DEPS)
	mkdir -p $(TRAY_SHELL_GALLERY)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-shell-test plain xembed

tray-shell-xembed-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-shell" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-shell-xembed-composite: tray-shell-check $(TRAY_SHELL_DEPS)
	mkdir -p $(TRAY_SHELL_GALLERY)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-shell-test composite xembed

tray-shell-crowd-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-shell" /gallery
tray-shell-crowd-plain: tray-shell-check $(TRAY_SHELL_DEPS)
	mkdir -p $(TRAY_SHELL_GALLERY)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-shell-test plain crowd

tray-shell-crowd-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-shell" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-shell-crowd-composite: tray-shell-check $(TRAY_SHELL_DEPS)
	mkdir -p $(TRAY_SHELL_GALLERY)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-shell-test composite crowd

tray-shell:
	@$(MAKE) -j1 -k -f tray-shell.mk \
		tray-shell-controls tray-shell-sni-plain tray-shell-sni-composite \
		tray-shell-xembed-plain tray-shell-xembed-composite \
		tray-shell-crowd-plain tray-shell-crowd-composite
