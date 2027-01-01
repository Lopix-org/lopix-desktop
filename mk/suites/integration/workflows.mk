SUITE := workflows
include tests/workflows/driver.mk

.PHONY: workflows workflows-composite workflows-required
$(call test-program,workflows,workflows/run,$(DRIVER_INPUTS) mk/suites/integration/workflows.mk)

workflows-required: override REQUIRE = required
workflows-required: workflows workflows-composite
workflows workflows-composite: SUITE_ARGS = $(REQUIRE)
