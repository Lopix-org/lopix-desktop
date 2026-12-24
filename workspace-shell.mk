include Makefile

.PHONY: workspace-shell workspace-shell-composite
workspace-shell workspace-shell-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-gallery" /gallery
workspace-shell-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
workspace-shell workspace-shell-composite: all build/lopix-shell build/workspace-shell-test
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 50 dbus-run-session -- /build/workspace-shell-test $(if $(filter workspace-shell-composite,$@),composite)

build/workspace-shell-test: tests/workspace_shell/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) workspace-shell.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

.PHONY: workspace-shell-diag workspace-shell-diag-composite workspace-shell-diag-transient workspace-shell-diag-transient-composite workspace-shell-diag-persistent workspace-shell-diag-persistent-composite
workspace-shell-diag: DIAG_MODE := delayed
workspace-shell-diag-composite: DIAG_MODE := delayed-composite
workspace-shell-diag-transient: DIAG_MODE := transient
workspace-shell-diag-transient-composite: DIAG_MODE := transient-composite
workspace-shell-diag-persistent: DIAG_MODE := persistent
workspace-shell-diag-persistent-composite: DIAG_MODE := persistent-composite
workspace-shell-diag workspace-shell-diag-composite workspace-shell-diag-transient workspace-shell-diag-transient-composite workspace-shell-diag-persistent workspace-shell-diag-persistent-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-gallery" /gallery
workspace-shell-diag-composite workspace-shell-diag-transient-composite workspace-shell-diag-persistent-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
workspace-shell-diag workspace-shell-diag-composite workspace-shell-diag-transient workspace-shell-diag-transient-composite workspace-shell-diag-persistent workspace-shell-diag-persistent-composite: all build/lopix-shell build/workspace-shell-diag
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 50 dbus-run-session -- /build/workspace-shell-diag $(DIAG_MODE)

build/workspace-shell-diag: tests/workspace_shell/diagnostic.fsc $(wildcard tests/integration/*.fsc) workspace-shell.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
