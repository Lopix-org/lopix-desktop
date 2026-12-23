include Makefile

CH_INPUTS = src/shell/clipboard_history.fsc tests/clipboard_history/run.fsc clipboard-history.mk $(SHARED_INPUTS)

.PHONY: clipboard-history-check clipboard-history-test
clipboard-history-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/clipboard_history.fsc
	$(COMPILE) --check tests/clipboard_history/run.fsc

build/clipboard-history-test: tests/clipboard_history/run.fsc $(CH_INPUTS) | build
	$(COMPILE) $< -o $@

clipboard-history-test: clipboard-history-check build/clipboard-history-test
	$(PRIVATE) timeout 30 /build/clipboard-history-test
