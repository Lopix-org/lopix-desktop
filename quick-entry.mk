include Makefile

QUICK_ENTRY_INPUTS = $(wildcard src/shell/quick_entry*.fsc) src/shell/panel.fsc \
	src/shell/widget_slots.fsc $(SHARED_INPUTS) quick-entry.mk
QUICK_ENTRY_TEST_INPUTS = tests/quick_entry/run.fsc $(QUICK_ENTRY_INPUTS)

.PHONY: quick-entry-check quick-entry-test quick-entry
quick-entry-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/quick_entry.fsc
	$(COMPILE) --check src/shell/quick_entry_view.fsc
	$(COMPILE) --check src/shell/panel.fsc
	$(COMPILE) --check src/shell/widget_slots.fsc
	$(COMPILE) -I tests --check tests/quick_entry/run.fsc

build/quick-entry-test: tests/quick_entry/run.fsc $(QUICK_ENTRY_TEST_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

quick-entry-test: quick-entry-check build/quick-entry-test
	$(PRIVATE) timeout 90 /build/quick-entry-test

quick-entry: quick-entry-test
