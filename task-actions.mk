include Makefile

.PHONY: task-actions task-actions-composite
task-actions task-actions-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/task-gallery" /gallery
task-actions-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
task-actions task-actions-composite: build/actions-test build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/task-gallery
	$(PRIVATE) timeout 60 dbus-run-session -- /build/actions-test $(if $(filter task-actions-composite,$@),composite)

build/actions-test: tests/task_actions/run.fsc tests/task_actions/terminal.fsc tests/response/close.fsc tests/workflows/driver.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) task-actions.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

CLOSE_TESTS = task-close task-close-composite task-sonic task-sonic-composite task-catalog task-catalog-composite
.PHONY: $(CLOSE_TESTS)
$(CLOSE_TESTS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv QT_QPA_PLATFORM xcb --setenv LIBGL_ALWAYS_SOFTWARE 1
task-close-composite task-sonic-composite task-catalog-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
task-close task-close-composite: build/lopix-session build/lopix-wm
$(CLOSE_TESTS): build/actions-test build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/actions-test $(if $(filter %-composite,$@),composite,plain) $(patsubst task-%,%,$(patsubst %-composite,%,$@))
