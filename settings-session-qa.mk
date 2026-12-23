# This suite drives the classic editor.
SETTINGS_HOST = legacy
include Makefile

.PHONY: settings-session-qa
settings-session-qa: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
settings-session-qa: build/lopix-session build/lopix-settings build/session-test build/session-qa
	mkdir -p build/$@
	$(PRIVATE) timeout 35 dbus-run-session -- /build/session-qa

build/session-qa: tests/session/run.fsc tests/settings_session_qa/profile.fsc $(wildcard tests/session/*.fsc tests/integration/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-session-qa.mk | build
	$(COMPILE) -I tests --overlay tests/session/profile.fsc tests/settings_session_qa/profile.fsc $< -o $@
