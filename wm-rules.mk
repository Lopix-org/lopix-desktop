include Makefile

.PHONY: wm-rules-check wm-rules-plain wm-rules-composite wm-rules-test
wm-rules-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/wm_rules/run.fsc

build/wm-rules-test: tests/wm_rules/run.fsc $(wildcard tests/integration/*.fsc) wm-rules.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

wm-rules-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
wm-rules-plain wm-rules-composite: wm-rules-check build/wm-rules-test build/lopix-wm
	$(PRIVATE) timeout 120 dbus-run-session -- /build/wm-rules-test

wm-rules-test: wm-rules-plain wm-rules-composite
