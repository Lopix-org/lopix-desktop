include Makefile

TRAY_SHELL_SOURCES = $(wildcard tests/tray_shell/*.fsc) mk/suites/tray/tray-shell.mk
TRAY_SHELL_GALLERY = build/tray-shell
TRAY_SHELL_DEPS = build/lopix-wm build/lopix-shell build/tray-sni-app \
	build/tray-xembed-app build/tray-plug-app build/tray-clock.so build/tray-shell-test

build/tray-sni-app: tests/tray_shell/sni_app.fsc $(TRAY_SHELL_SOURCES) \
	$(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) | build
	$(BUILD_TEST)

build/tray-xembed-app: tests/tray_shell/xembed_app.fsc tests/tray_shell/x11.fsc \
	$(TRAY_SHELL_SOURCES) $(SHARED_INPUTS) | build
	$(BUILD_TEST)

build/tray-plug-app: tests/tray_shell/plug_app.fsc tests/tray_shell/x11.fsc \
	$(TRAY_SHELL_SOURCES) $(SHARED_INPUTS) | build
	$(BUILD_TEST)

build/tray-shell-controls: tests/tray_shell/controls.fsc $(TRAY_SHELL_SOURCES) \
	$(wildcard src/shell/tray_*.fsc) $(wildcard src/notifications/*.fsc) \
	$(SHARED_INPUTS) | build
	$(BUILD_TEST)

build/tray-shell-test: tests/tray_shell/run.fsc $(TRAY_SHELL_SOURCES) \
	$(wildcard src/shell/*.fsc) $(SHARED_INPUTS) | build
	$(BUILD_TEST)

TRAY_SHELL_CASES := tray-shell-sni-plain tray-shell-sni-composite \
	tray-shell-xembed-plain tray-shell-xembed-composite tray-shell-crowd-plain tray-shell-crowd-composite
.PHONY: tray-shell tray-shell-check tray-shell-controls $(TRAY_SHELL_CASES)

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

$(TRAY_SHELL_CASES): PRIVATE_EXTRA = --bind "$(CURDIR)/$(TRAY_SHELL_GALLERY)" /gallery
$(filter %-composite,$(TRAY_SHELL_CASES)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(TRAY_SHELL_CASES): tray-shell-%: tray-shell-check $(TRAY_SHELL_DEPS)
	mkdir -p $(TRAY_SHELL_GALLERY)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/tray-shell-test $(lastword $(subst -, ,$*)) $(firstword $(subst -, ,$*))

tray-shell:
	@$(MAKE) LOPIX_SERIAL=1 -k -f mk/suites/tray/tray-shell.mk tray-shell-controls $(TRAY_SHELL_CASES)
