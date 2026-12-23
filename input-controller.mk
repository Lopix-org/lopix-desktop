include Makefile

INPUT_CTL_INPUTS = src/settings/input_controller.fsc src/shared/input_preferences.fsc tests/input_controller/run.fsc input-controller.mk $(SHARED_INPUTS)

.PHONY: input-controller-check input-controller-test
input-controller-check: $(LIB_INPUTS)
	$(COMPILE) --check src/settings/input_controller.fsc
	$(COMPILE) --check tests/input_controller/run.fsc

build/input-controller-test: tests/input_controller/run.fsc $(INPUT_CTL_INPUTS) | build
	$(COMPILE) $< -o $@

input-controller-test: input-controller-check build/input-controller-test
	$(PRIVATE) timeout 30 /build/input-controller-test
