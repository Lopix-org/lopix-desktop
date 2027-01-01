include Makefile

EDIT_SESSION_INPUTS = $(wildcard src/shell/*.fsc src/session/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/edit-session.mk

.PHONY: edit-session-check edit-session-test
edit-session-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/edit_session.fsc
	$(COMPILE) --check src/session/taskbar_edit.fsc

build/edit-session-test: $(wildcard tests/edit_session/*.fsc) $(EDIT_SESSION_INPUTS) | build
	$(COMPILE) -I tests tests/edit_session/run.fsc -o $@

edit-session-test: edit-session-check build/lopix-session build/edit-session-test
	$(PRIVATE) timeout 120 dbus-run-session -- /build/edit-session-test
