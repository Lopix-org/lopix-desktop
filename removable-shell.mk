include Makefile

.PHONY: removable-shell-check removable-shell-test
removable-shell-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shell/removable_media_ctl.fsc
	$(COMPILE) -I tests --check tests/removable_shell/run.fsc
	$(COMPILE) -I tests --check tests/removable_shell/opener.fsc

build/rm-shell-fixture: tests/removable_media/fixture.fsc removable-shell.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/rm-shell-opener: tests/removable_shell/opener.fsc removable-shell.mk | build
	$(COMPILE) $< -o $@
build/removable-shell-test: tests/removable_shell/run.fsc src/shell/removable_media_ctl.fsc src/shared/removable_media.fsc $(SHARED_INPUTS) removable-shell.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

removable-shell-test: removable-shell-check build/rm-shell-fixture build/rm-shell-opener build/removable-shell-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/removable-shell-test
