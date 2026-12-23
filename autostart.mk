include Makefile

.PHONY: autostart-check autostart-test
build/autostart-test: tests/autostart/run.fsc src/session/autostart.fsc autostart.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
autostart-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/autostart.fsc
	$(COMPILE) --check tests/autostart/run.fsc
autostart-test: autostart-check build/autostart-test
	$(PRIVATE) timeout 30 /build/autostart-test
