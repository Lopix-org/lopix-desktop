include Makefile

.PHONY: overview-plan-check overview-plan-test
build/overview-plan-run: tests/overview_plan/run.fsc src/shared/overview_plan.fsc overview-plan.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

overview-plan-check: build/overview-plan-run
overview-plan-test: build/overview-plan-run
	$(PRIVATE) timeout 30 /build/overview-plan-run
