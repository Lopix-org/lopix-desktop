include Makefile

SS_INPUTS = src/shell/shell_surfaces.fsc src/shell/main.fsc src/wm/overview_ctl.fsc src/shared/overview_plan.fsc src/shell/removable_media_ctl.fsc src/shared/removable_media.fsc src/shell/bluetooth_ctl.fsc src/shared/bluetooth.fsc src/shell/clipboard_history.fsc tests/shell_surfaces/run.fsc shell-surfaces.mk $(SHARED_INPUTS)

.PHONY: shell-surfaces-check shell-surfaces-test
shell-surfaces-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/shell_surfaces.fsc
	$(COMPILE) -I tests --check tests/shell_surfaces/run.fsc

build/shell-surfaces-test: tests/shell_surfaces/run.fsc $(SS_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

shell-surfaces-test: shell-surfaces-check build/shell-surfaces-test build/lopix-shell
	$(PRIVATE) timeout 45 dbus-run-session -- /build/shell-surfaces-test