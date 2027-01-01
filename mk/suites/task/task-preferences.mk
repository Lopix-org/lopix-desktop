include Makefile

build/task-preferences-run: tests/task_preferences/run.fsc src/shared/task_preferences.fsc src/session/task_preferences.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/suites/task/task-preferences.mk | build
	$(COMPILE) --check src/shared/task_preferences.fsc
	$(COMPILE) --check src/session/task_preferences.fsc
	$(COMPILE) --check tests/task_preferences/run.fsc
	$(COMPILE) $< -o $@

.PHONY: task-preferences-check task-preferences-test
task-preferences-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/task_preferences.fsc
	$(COMPILE) --check src/session/task_preferences.fsc
	$(COMPILE) --check tests/task_preferences/run.fsc

task-preferences-test: task-preferences-check build/lopix-session build/task-preferences-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-preferences-run
