include Makefile

# The session takes back a display change on its own. Two monitors.
.PHONY: display-trial
build/display-trial-test: tests/display_trial/run.fsc tests/displays/adaptive.fsc $(wildcard tests/integration/*.fsc) tests/live/harness.fsc mk/suites/display/display-trial.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
display-trial: build/display-trial-test build/lopix-session build/lopix-wm build/lopix-shell
display-trial:
	$(PRIVATE) timeout 120 dbus-run-session -- /build/display-trial-test
