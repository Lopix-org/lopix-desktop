include Makefile

.PHONY: task-live
task-live: build/task-live-test build/lopix-session build/lopix-wm build/lopix-shell | build
	mkdir -p build/task-live
	$(PRIVATE) timeout 90 dbus-run-session -- /build/task-live-test

build/task-live-test: tests/task_live/run.fsc $(wildcard tests/integration/*.fsc) task-live.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

task-live: PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1 --bind "$(CURDIR)/build/task-live" /gallery
