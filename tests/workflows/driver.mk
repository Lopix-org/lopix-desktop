include Makefile

DRIVER_INPUTS := tests/workflows/driver.fsc tests/integration/xlib.fsc tests/workflows/driver.mk
$(SUITE)-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(SUITE) $(SUITE)-composite: PRIVATE_EXTRA += --perms 0700 --dir /tmp/runtime \
	--setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GDK_BACKEND x11 \
	--setenv GSK_RENDERER cairo --setenv QT_QPA_PLATFORM xcb \
	--setenv MOZ_ENABLE_WAYLAND 0 --setenv LIBGL_ALWAYS_SOFTWARE 1
$(SUITE) $(SUITE)-composite: build/$(SUITE) build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout -k 3 100 dbus-run-session -- /build/$(SUITE) $@ $(SUITE_ARGS)
