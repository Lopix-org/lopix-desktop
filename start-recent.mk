include Makefile

build/start-recent: tests/start_recent/run.fsc src/shell/start_recent.fsc start-recent.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check src/shell/start_recent.fsc
	$(COMPILE) --check tests/start_recent/run.fsc
	$(COMPILE) -I tests $< -o $@

.PHONY: start-recent start-recent-check
start-recent-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/start_recent.fsc
	$(COMPILE) --check tests/start_recent/run.fsc

start-recent: build/start-recent
	$(PRIVATE) timeout 60 dbus-run-session -- /build/start-recent
