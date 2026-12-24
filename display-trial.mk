include Makefile

# The session takes back a display change on its own. Two monitors.
.PHONY: display-trial display-trial-composite
build/display-trial-test: tests/display_trial/run.fsc $(wildcard tests/integration/*.fsc) tests/live/harness.fsc display-trial.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
display-trial display-trial-composite: build/display-trial-test build/lopix-session build/lopix-wm build/lopix-shell
display-trial:
	$(PRIVATE) timeout 120 dbus-run-session -- /build/display-trial-test
display-trial-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
display-trial-composite:
	$(PRIVATE) timeout 120 dbus-run-session -- /build/display-trial-test composite
