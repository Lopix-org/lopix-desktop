include Makefile

DC_INPUTS = src/settings/decoration_ctl.fsc src/shared/decoration_prefs.fsc tests/decoration_ctl/run.fsc decoration-ctl.mk $(SHARED_INPUTS)

.PHONY: decoration-ctl-check decoration-ctl-test
decoration-ctl-check: $(LIB_INPUTS)
	$(COMPILE) --check src/settings/decoration_ctl.fsc
	$(COMPILE) --check tests/decoration_ctl/run.fsc

build/decoration-ctl-test: tests/decoration_ctl/run.fsc $(DC_INPUTS) | build
	$(COMPILE) $< -o $@

decoration-ctl-test: decoration-ctl-check build/decoration-ctl-test
	$(PRIVATE) timeout 30 /build/decoration-ctl-test
