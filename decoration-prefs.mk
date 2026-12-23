include Makefile

DECORATION_PREFS_INPUTS := $(SHARED_INPUTS) decoration-prefs.mk

build/decoration-prefs-run: tests/decoration_prefs/run.fsc src/shared/decoration_prefs.fsc $(DECORATION_PREFS_INPUTS) | build
	$(COMPILE) --check src/shared/decoration_prefs.fsc
	$(COMPILE) --check tests/decoration_prefs/run.fsc
	$(COMPILE) $< -o $@

.PHONY: decoration-prefs-check decoration-prefs-test
decoration-prefs-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/decoration_prefs.fsc
	$(COMPILE) --check tests/decoration_prefs/run.fsc

decoration-prefs-test: decoration-prefs-check build/decoration-prefs-run
	$(PRIVATE) timeout 30 /build/decoration-prefs-run
