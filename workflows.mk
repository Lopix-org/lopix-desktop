include Makefile

.PHONY: workflows workflows-composite workflows-required
build/workflows: tests/workflows/run.fsc tests/integration/xlib.fsc workflows.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

workflows-required: override REQUIRE = required
workflows-required: workflows workflows-composite
workflows-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
workflows workflows-composite: PRIVATE_EXTRA += --perms 0700 --dir /tmp/runtime \
	--setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GDK_BACKEND x11 \
	--setenv GSK_RENDERER cairo --setenv QT_QPA_PLATFORM xcb \
	--setenv MOZ_ENABLE_WAYLAND 0 --setenv LIBGL_ALWAYS_SOFTWARE 1
workflows workflows-composite: build/workflows build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout -k 3 100 dbus-run-session -- /build/workflows $@ $(REQUIRE)
