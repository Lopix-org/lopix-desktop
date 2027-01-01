include Makefile

.PHONY: wm-rules-check wm-rules-plain wm-rules-composite wm-rules-test
wm-rules-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/wm_rules/run.fsc

$(call test-program,wm-rules-test,wm_rules/run,$(wildcard tests/integration/*.fsc) mk/suites/wm/wm-rules.mk)

wm-rules-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
wm-rules-plain wm-rules-composite: wm-rules-check build/wm-rules-test build/lopix-wm
	$(PRIVATE) timeout 120 dbus-run-session -- /build/wm-rules-test

wm-rules-test: wm-rules-plain wm-rules-composite
