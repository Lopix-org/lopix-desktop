include Makefile

.PHONY: start-cold-click-check start-cold-click
start-cold-click-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/launcher_press.fsc
	$(COMPILE) -I tests --check tests/start_cold_click/run.fsc

build/start-cold-click-test: tests/start_cold_click/run.fsc src/shell/launcher_press.fsc start-cold-click.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

start-cold-click: start-cold-click-check build/start-cold-click-test
	$(PRIVATE) timeout 30 /build/start-cold-click-test
