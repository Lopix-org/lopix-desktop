include Makefile

.PHONY: clipboard-check clipboard-plain clipboard-composite clipboard-test

clipboard-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/clipboard/run.fsc
	$(COMPILE) --check src/session/clipboard.fsc

build/clipboard-test: tests/clipboard/run.fsc src/session/clipboard.fsc clipboard.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

clipboard-plain: build/clipboard-test
	$(PRIVATE) timeout 60 /build/clipboard-test

clipboard-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
clipboard-composite: build/clipboard-test
	$(PRIVATE) timeout 60 /build/clipboard-test composite

clipboard-test: clipboard-plain clipboard-composite
