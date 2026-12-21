include Makefile

.PHONY: task-transients task-transients-composite task-transients-settle-diagnostic
task-transients task-transients-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-gallery" /gallery
task-transients-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
task-transients task-transients-composite: all build/task-transients-test
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-transients-test $(if $(filter task-transients-composite,$@),composite)

task-transients-settle-diagnostic: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-gallery" /gallery
task-transients-settle-diagnostic: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
task-transients-settle-diagnostic: all build/task-transients-test
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 60 dbus-run-session -- /build/task-transients-test composite settle

build/task-transients-test: tests/task_transients/run.fsc $(wildcard tests/integration/*.fsc) task-transients.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
