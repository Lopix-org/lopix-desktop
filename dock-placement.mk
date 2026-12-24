include Makefile

.PHONY: dock-placement dock-placement-composite
dock-placement dock-placement-composite: PRIVATE_EXTRA = --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv QT_QPA_PLATFORM xcb --setenv LIBGL_ALWAYS_SOFTWARE 1
dock-placement-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
dock-placement dock-placement-composite: build/dock-placement-test build/lopix-shell build/lopix-wm
	$(PRIVATE) timeout 40 dbus-run-session -- /build/dock-placement-test $(if $(filter dock-placement-composite,$@),composite)
	$(PRIVATE) timeout 40 dbus-run-session -- /build/dock-placement-test $(if $(filter dock-placement-composite,$@),composite,plain) handoff

build/dock-placement-test: tests/dock_placement/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) dock-placement.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
