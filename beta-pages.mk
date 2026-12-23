include Makefile

BP_INPUTS = src/settings/modules/beta_pages.fsc src/settings/input_controller.fsc src/session/wallpaper_ctl.fsc src/settings/decoration_ctl.fsc src/wm/rules_ctl.fsc src/shared/print_jobs.fsc src/shared/xsettings_wire.fsc tests/beta_pages/run.fsc tests/print_jobs/fixture.fsc beta-pages.mk $(SHARED_INPUTS)

.PHONY: beta-pages-check beta-pages-test
beta-pages-check: $(LIB_INPUTS)
	$(COMPILE) --check src/settings/modules/beta_pages.fsc
	$(COMPILE) --check tests/beta_pages/run.fsc
	$(COMPILE) --check tests/print_jobs/fixture.fsc

build/bp-print-fixture: tests/print_jobs/fixture.fsc $(BP_INPUTS) | build
	$(COMPILE) $< -o $@

build/beta-pages-test: tests/beta_pages/run.fsc $(BP_INPUTS) | build
	$(COMPILE) $< -o $@

beta-pages-test: beta-pages-check build/bp-print-fixture build/beta-pages-test
	$(PRIVATE) timeout 45 /build/beta-pages-test
