SUITE := workflows
include tests/workflows/driver.mk

.PHONY: workflows workflows-composite workflows-required
build/workflows: tests/workflows/run.fsc $(DRIVER_INPUTS) workflows.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

workflows-required: override REQUIRE = required
workflows-required: workflows workflows-composite
workflows workflows-composite: SUITE_ARGS = $(REQUIRE)
