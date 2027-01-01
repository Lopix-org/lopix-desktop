include Makefile

.PHONY: start-window-actions-check start-window-actions start-window-actions-legacy start-window-actions-v5

start-window-actions-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/start_window_actions/run.fsc

build/start-window-actions-test: tests/start_window_actions/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) mk/suites/start/start-window-actions.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

# With the compositor only: nothing here looks at the picture.
start-window-actions: start-window-actions-legacy start-window-actions-v5

start-window-actions-legacy start-window-actions-v5: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
start-window-actions-legacy start-window-actions-v5: build/start-window-actions-test build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-window-actions-test composite $(patsubst start-window-actions-%,%,$@)
