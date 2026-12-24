include Makefile

.PHONY: screenshot-tool-check screenshot-tool-plain screenshot-tool-composite screenshot-tool-test
CAPTURE_INPUTS := $(wildcard src/shell/capture/*.fsc)
screenshot-tool-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/screenshot_tool.fsc

build/lopix-screenshot: src/shell/screenshot_tool.fsc src/shared/screenshot.fsc $(CAPTURE_INPUTS) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

screenshot-tool-plain: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/screenshot_tool" /shot-tests
screenshot-tool-plain: screenshot-tool-check build/lopix-screenshot
	$(PRIVATE) timeout 60 python3 /shot-tests/run_suite.py plain

screenshot-tool-composite: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/screenshot_tool" /shot-tests --ro-bind "$(abspath $(COMPOSITE))" /composite
screenshot-tool-composite: screenshot-tool-check build/lopix-screenshot
	$(PRIVATE) timeout 60 python3 /shot-tests/run_suite.py composite

screenshot-tool-test: screenshot-tool-plain screenshot-tool-composite
