include Makefile

RB_INPUTS = src/shared/real_backends.fsc src/shared/audio.fsc src/shared/input_preferences.fsc tests/real_backends/run.fsc real-backends.mk $(SHARED_INPUTS)

.PHONY: real-backends-check real-backends-test
real-backends-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/real_backends.fsc
	$(COMPILE) -I tests --check tests/real_backends/run.fsc

build/real-backends-test: tests/real_backends/run.fsc $(RB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

real-backends-test: real-backends-check build/real-backends-test
	$(PRIVATE) timeout 30 /build/real-backends-test