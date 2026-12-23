include Makefile

DH_INPUTS = src/shell/desktop_host.fsc src/shell/main.fsc src/shell/desktop_ctl.fsc src/shared/desktop_layout.fsc src/shell/status_widgets_ctl.fsc src/shared/status_widgets.fsc tests/desktop_host/run.fsc desktop-host.mk $(SHARED_INPUTS)

.PHONY: desktop-host-check desktop-host-test
desktop-host-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/desktop_host.fsc
	$(COMPILE) -I tests --check tests/desktop_host/run.fsc

build/desktop-host-test: tests/desktop_host/run.fsc $(DH_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

desktop-host-test: desktop-host-check build/desktop-host-test build/lopix-shell
	$(PRIVATE) timeout 30 /build/desktop-host-test