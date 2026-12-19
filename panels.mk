include Makefile

.PHONY: panels panels-composite
panels-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
panels panels-composite: build/panels-test build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 45 dbus-run-session -- /build/panels-test $(if $(filter panels-composite,$@),composite)

build/panels-test: tests/panels/run.fsc $(wildcard tests/integration/*.fsc) panels.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
