include Makefile

IDLE_SOURCE_INPUTS = src/session/idle_source.fsc src/session/power_idle.fsc tests/idle_source/run.fsc idle-source.mk $(SHARED_INPUTS)

build/idle-source-run: tests/idle_source/run.fsc $(IDLE_SOURCE_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

idle-source-plain idle-source-composite: PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1
idle-source-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite

.PHONY: idle-source-check idle-source-plain idle-source-composite idle-source-test
idle-source-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/idle_source.fsc
	$(COMPILE) -I tests --check tests/idle_source/run.fsc
idle-source-plain: idle-source-check build/idle-source-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/idle-source-run
idle-source-composite: idle-source-check build/idle-source-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/idle-source-run composite
idle-source-test: idle-source-plain idle-source-composite
