include Makefile

build/profile-bundle-run: tests/profile_bundle/run.fsc src/shared/profile_bundle.fsc $(SHARED_INPUTS) profile-bundle.mk | build
	$(COMPILE) --check src/shared/profile_bundle.fsc
	$(COMPILE) --check tests/profile_bundle/run.fsc
	$(COMPILE) $< -o $@

.PHONY: profile-bundle-check profile-bundle-test
profile-bundle-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/profile_bundle.fsc
	$(COMPILE) --check tests/profile_bundle/run.fsc

profile-bundle-test: profile-bundle-check build/profile-bundle-run
	$(PRIVATE) timeout 30 /build/profile-bundle-run
