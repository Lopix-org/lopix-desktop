include Makefile

.PHONY: live-edit-test
live-edit-test: build/live-edit-test build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 150 dbus-run-session -- /build/live-edit-test

build/live-edit-test: tests/live_edit/run.fsc $(wildcard tests/integration/*.fsc tests/desktop_setup/*.fsc) tests/live/harness.fsc tests/settings_frame_access/reader.fsc mk/suites/desktop/live-edit.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
