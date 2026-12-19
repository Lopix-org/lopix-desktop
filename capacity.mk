SUITE := capacity
include tests/workflows/driver.mk

.PHONY: capacity capacity-composite capacity-all
build/capacity: tests/capacity/run.fsc tests/capacity/sample.fsc tests/capacity/resources.fsc $(DRIVER_INPUTS) capacity.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

capacity-all: capacity capacity-composite
