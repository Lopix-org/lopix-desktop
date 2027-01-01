SUITE := capacity
include tests/workflows/driver.mk

.PHONY: capacity capacity-composite capacity-all
$(call test-program,capacity,capacity/run,tests/capacity/sample.fsc tests/capacity/resources.fsc $(DRIVER_INPUTS) mk/suites/integration/capacity.mk)

capacity-all: capacity capacity-composite
