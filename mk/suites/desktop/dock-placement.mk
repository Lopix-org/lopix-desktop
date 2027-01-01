include Makefile

.PHONY: dock-placement
dock-placement: PRIVATE_EXTRA = --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv QT_QPA_PLATFORM xcb --setenv LIBGL_ALWAYS_SOFTWARE 1
dock-placement: build/dock-placement-test build/lopix-shell build/lopix-wm
	$(PRIVATE) timeout 40 dbus-run-session -- /build/dock-placement-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/dock-placement-test plain handoff

build/dock-placement-test: tests/dock_placement/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) mk/suites/desktop/dock-placement.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
