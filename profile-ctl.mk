include Makefile

PC_INPUTS = src/settings/profile_ctl.fsc src/shared/profile_bundle.fsc tests/profile_ctl/run.fsc profile-ctl.mk $(SHARED_INPUTS)

.PHONY: profile-ctl-check profile-ctl-test
profile-ctl-check: $(LIB_INPUTS)
	$(COMPILE) --check src/settings/profile_ctl.fsc
	$(COMPILE) --check tests/profile_ctl/run.fsc

build/profile-ctl-test: tests/profile_ctl/run.fsc $(PC_INPUTS) | build
	$(COMPILE) $< -o $@

profile-ctl-test: profile-ctl-check build/profile-ctl-test
	$(PRIVATE) timeout 30 /build/profile-ctl-test
