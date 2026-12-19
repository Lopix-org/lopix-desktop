include Makefile

.PHONY: workspace-shell workspace-shell-composite
workspace-shell workspace-shell-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-gallery" /gallery
workspace-shell-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
workspace-shell workspace-shell-composite: all build/lopix-shell build/workspace-shell-test
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 50 dbus-run-session -- /build/workspace-shell-test $(if $(filter workspace-shell-composite,$@),composite)

build/workspace-shell-test: tests/workspace_shell/run.fsc $(wildcard tests/integration/*.fsc) workspace-shell.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
