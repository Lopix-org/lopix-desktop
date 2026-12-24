include Makefile

QUICK_SHELL_INPUTS = src/shell/quick_shell.fsc src/shell/quick_host.fsc \
	src/shell/quick_entry.fsc src/shell/quick_entry_view.fsc \
	src/shell/quick_order.fsc src/shell/quick_accessibility.fsc \
	src/shell/quick_power.fsc src/shell/quick_view.fsc src/shell/quick_audio.fsc src/shell/quick_network.fsc \
	src/shell/status_live.fsc src/shell/status_icons.fsc \
	src/shell/status_panel.fsc src/shell/status_parts.fsc src/shell/status_sound.fsc src/shell/task_media.fsc src/shell/task_paint.fsc $(SHARED_INPUTS) quick-shell.mk

.PHONY: quick-shell-check quick-shell-test
quick-shell-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/quick_shell.fsc
	$(COMPILE) -I tests --check tests/quick_shell/run.fsc

build/quick-shell-test: tests/quick_shell/run.fsc $(QUICK_SHELL_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

quick-shell-test: quick-shell-check build/quick-shell-test
	$(PRIVATE) timeout 60 /build/quick-shell-test

quick-shell: quick-shell-test
