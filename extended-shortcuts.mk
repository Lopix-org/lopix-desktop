include Makefile

ES_INPUTS = src/shared/extended_shortcuts.fsc src/shared/shortcuts.fsc tests/extended_shortcuts/run.fsc extended-shortcuts.mk $(SHARED_INPUTS)

.PHONY: extended-shortcuts-check extended-shortcuts-test
extended-shortcuts-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/extended_shortcuts.fsc
	$(COMPILE) --check tests/extended_shortcuts/run.fsc

build/extended-shortcuts-test: tests/extended_shortcuts/run.fsc $(ES_INPUTS) | build
	$(COMPILE) $< -o $@

extended-shortcuts-test: extended-shortcuts-check build/extended-shortcuts-test
	$(PRIVATE) timeout 30 /build/extended-shortcuts-test
