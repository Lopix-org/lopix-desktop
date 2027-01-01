include Makefile

.PHONY: clipboard-check clipboard-plain clipboard-composite clipboard-test

clipboard-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/clipboard/run.fsc
	$(COMPILE) --check src/session/clipboard.fsc

$(call test-program,clipboard-test,clipboard/run,src/session/clipboard.fsc mk/suites/session/clipboard.mk)

clipboard-plain: build/clipboard-test
	$(PRIVATE) timeout 60 /build/clipboard-test

clipboard-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
clipboard-composite: build/clipboard-test
	$(PRIVATE) timeout 60 /build/clipboard-test composite

clipboard-test: clipboard-plain clipboard-composite
