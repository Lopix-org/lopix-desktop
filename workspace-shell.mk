include Makefile

.PHONY: workspace-shell
workspace-shell: PRIVATE_EXTRA = --bind "$(CURDIR)/build/workspace-shell-gallery" /gallery
workspace-shell: all build/workspace-shell-test
	mkdir -p build/workspace-shell-gallery
	$(PRIVATE) timeout 50 dbus-run-session -- /build/workspace-shell-test

build/workspace-shell-test: tests/workspace_shell/run.fsc $(wildcard tests/integration/*.fsc) workspace-shell.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
