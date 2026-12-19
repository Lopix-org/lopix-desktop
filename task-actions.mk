include Makefile

.PHONY: task-actions task-actions-composite
task-actions task-actions-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-gallery" /gallery
task-actions-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
task-actions task-actions-composite: build/actions-test build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/task-gallery
	$(PRIVATE) timeout 60 dbus-run-session -- /build/actions-test $(if $(filter task-actions-composite,$@),composite)

build/actions-test: tests/task_actions/run.fsc $(wildcard tests/integration/*.fsc) task-actions.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
