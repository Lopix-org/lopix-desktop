include Makefile

.PHONY: widgets-check widgets-test
widgets-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/widgets/run.fsc

build/widgets-test: tests/widgets/run.fsc widgets.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

widgets-test: widgets-check build/widgets-test
	$(PRIVATE) timeout 10 dbus-run-session -- /build/widgets-test
