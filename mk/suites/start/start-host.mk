include Makefile

build/start-host-test: tests/start_host/run.fsc $(wildcard src/shell/*.fsc) $(SHARED_INPUTS) mk/suites/start/start-host.mk | build
	$(SHELL_COMPILE) --check tests/start_host/run.fsc
	$(SHELL_COMPILE) -I tests tests/start_host/run.fsc -o $@

.PHONY: start-host start-host-check
start-host-check: $(LIB_INPUTS)
	$(SHELL_COMPILE) --check tests/start_host/run.fsc

start-host: build/start-host-test
	$(PRIVATE) timeout 60 /build/start-host-test
