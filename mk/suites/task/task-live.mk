include Makefile

.PHONY: task-live
task-live: build/task-live-test build/lopix-session build/lopix-wm build/lopix-shell | build
	mkdir -p build/task-live
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-live-test

build/task-live-test: tests/task_live/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) mk/suites/task/task-live.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

task-live: PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/task-live" /gallery

.PHONY: task-live-prefs
task-live-prefs: build/task-live-prefs-test build/lopix-session | build
	mkdir -p build/task-live-prefs
	$(PRIVATE) timeout 30 dbus-run-session -- /build/task-live-prefs-test

build/task-live-prefs-test: tests/task_live/prefs.fsc $(wildcard tests/integration/*.fsc) mk/suites/task/task-live.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
