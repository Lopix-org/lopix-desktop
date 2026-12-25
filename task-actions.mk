include Makefile

build/actions-test: tests/task_actions/run.fsc tests/task_actions/terminal.fsc tests/response/close.fsc tests/workflows/driver.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) task-actions.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

CLOSE_TESTS = task-close task-sonic task-catalog
.PHONY: $(CLOSE_TESTS)
$(CLOSE_TESTS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv QT_QPA_PLATFORM xcb --setenv LIBGL_ALWAYS_SOFTWARE 1 --ro-bind "$(abspath $(COMPOSITE))" /composite
task-close: build/lopix-session build/lopix-wm
$(CLOSE_TESTS): build/actions-test build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/actions-test composite $(patsubst task-%,%,$@)
