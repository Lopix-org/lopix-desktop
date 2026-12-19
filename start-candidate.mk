include Makefile

build/start-candidate: tests/start_candidate/run.fsc $(wildcard tests/start_candidate/*.fsc) tests/integration/xlib.fsc tests/integration/process.fsc $(SHARED_INPUTS) start-candidate.mk | build
	$(COMPILE) -I tests $< -o $@

.PHONY: start-candidate start-candidate-composite
start-candidate-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
start-candidate start-candidate-composite: build/start-candidate
	$(PRIVATE) timeout 40 dbus-run-session -- /build/start-candidate $@
