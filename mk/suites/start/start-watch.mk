include Makefile

.PHONY: start-watch-check start-watch-test
build/start-watch-test: tests/start_watch/run.fsc $(SHELL_INPUTS) mk/suites/start/start-watch.mk | build
	$(SHELL_COMPILE) --check $<
	$(SHELL_COMPILE) $< -o $@

start-watch-check: $(LIB_INPUTS)
	$(SHELL_COMPILE) --check tests/start_watch/run.fsc

start-watch-test: build/start-watch-test build/lopix-session
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-watch-test
