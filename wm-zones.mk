include Makefile

.PHONY: wm-zones-check wm-zones-plain wm-zones-composite wm-zones-test
wm-zones-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/wm_zones/run.fsc

build/wm-zones-test: tests/wm_zones/run.fsc $(wildcard tests/integration/*.fsc) wm-zones.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

wm-zones-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
wm-zones-plain wm-zones-composite: wm-zones-check build/wm-zones-test build/lopix-wm
	$(PRIVATE) timeout 120 dbus-run-session -- /build/wm-zones-test

wm-zones-test: wm-zones-plain wm-zones-composite
