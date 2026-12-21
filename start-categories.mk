include Makefile

SHELL_CATALOG_INPUTS := $(wildcard src/shell/catalog.fsc src/shell/art.fsc src/shell/pins.fsc)

build/start-categories: tests/start_categories/run.fsc src/shell/start_categories.fsc $(SHELL_CATALOG_INPUTS) start-categories.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check tests/start_categories/run.fsc
	$(COMPILE) --check src/shell/start_categories.fsc
	$(COMPILE) -I tests tests/start_categories/run.fsc -o $@

.PHONY: start-categories start-categories-check
start-categories-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/start_categories.fsc
	$(COMPILE) --check tests/start_categories/run.fsc

start-categories: build/start-categories
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-categories
