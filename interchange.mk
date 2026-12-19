include Makefile

.PHONY: interchange interchange-off interchange-external interchange-composite
interchange: interchange-off interchange-external interchange-composite

build/interchange: tests/interchange/run.fsc tests/workflows/driver.fsc tests/integration/xlib.fsc interchange.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

interchange-external: PRIVATE_EXTRA += --ro-bind "$(abspath $(or $(XCOMPMGR),$(error Set XCOMPMGR to the xcompmgr executable)))" /manager
interchange-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /manager
interchange-off interchange-external interchange-composite: PRIVATE_EXTRA += \
	--ro-bind "$(abspath $(FEATHERPAD_ROOT))" /qt \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv GDK_BACKEND x11 --setenv GSK_RENDERER cairo --setenv QT_QPA_PLATFORM xcb \
	--setenv MOZ_ENABLE_WAYLAND 0 --setenv LIBGL_ALWAYS_SOFTWARE 1
interchange-off interchange-external interchange-composite: build/interchange build/lopix-session build/lopix-wm build/lopix-shell
	test -n "$(FEATHERPAD_ROOT)" -a -x "$(FEATHERPAD_ROOT)/usr/bin/featherpad"
	$(PRIVATE) timeout -k 3 120 dbus-run-session -- /build/interchange $@
