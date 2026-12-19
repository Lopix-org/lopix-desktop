include Makefile

.PHONY: workspace-session
workspace-session: build/workspace-session-test build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 40 dbus-run-session -- /build/workspace-session-test

build/workspace-session-test: tests/workspace_session/run.fsc tests/integration/xlib.fsc $(SHARED_INPUTS) workspace-session.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
