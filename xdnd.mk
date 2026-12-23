include Makefile

.PHONY: xdnd-check xdnd-plain xdnd-composite xdnd-test

xdnd-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/xdnd/run.fsc
	$(COMPILE) --check src/session/xdnd.fsc

build/xdnd-test: tests/xdnd/run.fsc src/session/xdnd.fsc xdnd.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

xdnd-plain: build/xdnd-test
	$(PRIVATE) timeout 60 /build/xdnd-test

xdnd-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
xdnd-composite: build/xdnd-test
	$(PRIVATE) timeout 60 /build/xdnd-test composite

xdnd-test: xdnd-plain xdnd-composite
