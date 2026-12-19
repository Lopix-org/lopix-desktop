include Makefile

.PHONY: task-actions task-actions-composite
task-actions task-actions-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-gallery" /gallery
task-actions-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
task-actions task-actions-composite: build/actions-test build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/task-gallery
	$(PRIVATE) timeout 60 dbus-run-session -- /build/actions-test $(if $(filter task-actions-composite,$@),composite)

build/actions-test: tests/task_actions/run.fsc tests/task_actions/terminal.fsc tests/response/close.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) task-actions.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

.PHONY: task-close task-close-composite
task-close task-close-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv QT_QPA_PLATFORM xcb --setenv LIBGL_ALWAYS_SOFTWARE 1
task-close-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
task-close task-close-composite: build/actions-test build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/actions-test $(if $(filter task-close-composite,$@),composite,plain) close
