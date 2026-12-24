include Makefile

.PHONY: start-window-actions-check start-window-actions start-window-actions-plain start-window-actions-composite

start-window-actions-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/start_window_actions/run.fsc

build/start-window-actions-test: tests/start_window_actions/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) start-window-actions.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

start-window-actions: start-window-actions-plain start-window-actions-composite

start-window-actions-plain: build/start-window-actions-test build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-window-actions-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-window-actions-test v5

start-window-actions-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
start-window-actions-composite: build/start-window-actions-test build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-window-actions-test composite
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-window-actions-test composite v5
