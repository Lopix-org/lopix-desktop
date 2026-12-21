include Makefile

QUICK_ENTRY_INPUTS = $(wildcard src/shell/quick_entry*.fsc) src/shell/panel.fsc \
	src/shell/widget_slots.fsc $(SHARED_INPUTS) quick-entry.mk
QUICK_ENTRY_TEST_INPUTS = tests/quick_entry/run.fsc $(QUICK_ENTRY_INPUTS)
QUICK_ENTRY_RENDER_INPUTS = tests/quick_entry/render.fsc $(QUICK_ENTRY_INPUTS)

build/quick-entry:
	mkdir -p $@

.PHONY: quick-entry-check quick-entry-test quick-entry-render quick-entry
quick-entry-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/quick_entry.fsc
	$(COMPILE) --check src/shell/quick_entry_view.fsc
	$(COMPILE) --check src/shell/panel.fsc
	$(COMPILE) --check src/shell/widget_slots.fsc
	$(COMPILE) -I tests --check tests/quick_entry/run.fsc
	$(COMPILE) -I tests --check tests/quick_entry/render.fsc

build/quick-entry-test: tests/quick_entry/run.fsc $(QUICK_ENTRY_TEST_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

quick-entry-test: quick-entry-check build/quick-entry-test
	$(PRIVATE) timeout 90 /build/quick-entry-test

build/quick-entry-render: tests/quick_entry/render.fsc $(QUICK_ENTRY_RENDER_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

quick-entry-render: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-entry" /gallery
quick-entry-render: quick-entry-check build/quick-entry-render | build/quick-entry
	mkdir -p build/quick-entry
	$(PRIVATE) timeout 60 /build/quick-entry-render

quick-entry: quick-entry-test quick-entry-render
