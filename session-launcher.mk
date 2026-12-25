include notifications.mk

.PHONY: session-launcher-check session-launcher-test
session-launcher-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/launcher.fsc
	$(COMPILE) -I tests --check tests/session_launcher/fake_session.fsc
	$(COMPILE) -I tests --check tests/session_launcher/fake_server.fsc
	$(COMPILE) -I tests --check tests/session_launcher/auto_helper.fsc
	$(COMPILE) -I tests --check tests/session_launcher/run.fsc
	$(COMPILE) -I tests --check tests/session_launcher/crash_app.fsc
	$(COMPILE) -I tests --check tests/session_launcher/crash.fsc
	$(COMPILE) -I tests --check tests/session_launcher/units.fsc

build/lopix-session-launcher: $(wildcard src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) src/session/launcher.fsc -o $@

build/lopix-safe: src/session/safe_question.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

build/sl-fake-session: tests/session_launcher/fake_session.fsc src/shared/bus.fsc $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/sl-auto-helper: tests/session_launcher/auto_helper.fsc | build
	$(COMPILE) $< -o $@

build/sl-fake-server: tests/session_launcher/fake_server.fsc | build
	$(COMPILE) $< -o $@

build/session-launcher-test: tests/session_launcher/run.fsc $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

session-launcher-test: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/session" /session
session-launcher-test: session-launcher-check build/lopix-session-launcher build/sl-fake-session build/sl-fake-server build/sl-auto-helper build/session-launcher-test build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 180 /build/session-launcher-test

# Crash cleanup : kills the launcher around a real desktop.
build/sl-crash-app: tests/session_launcher/crash_app.fsc tests/session_launcher/procs.fsc | build
	$(COMPILE) -I tests $< -o $@

build/session-launcher-crash-test: tests/session_launcher/crash.fsc tests/session_launcher/programs.fsc tests/session_launcher/procs.fsc $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/sl-open-app: tests/session_launcher/open_app.fsc | build
	$(COMPILE) $< -o $@

# Also what is left of a crash , with a stand-in for coredumpctl, and
# the programs that come back after login : CRASH_CASE=programs.
.PHONY: session-launcher-crash-test
session-launcher-crash-test: private PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite \
	--overlay-src /usr/bin --tmp-overlay /usr/bin --ro-bind "$(CURDIR)/build/sl-crash-app" /usr/bin/coredumpctl \
	--ro-bind "$(abspath $(FEATHERPAD_ROOT))" /qt --setenv QT_QPA_PLATFORM xcb --setenv GDK_BACKEND x11
session-launcher-crash-test: session-launcher-check build/lopix-session-launcher build/sl-crash-app build/sl-open-app build/session-launcher-crash-test build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/lopix-settings build/lopix-safe
	$(PRIVATE) timeout 400 /build/session-launcher-crash-test $(CRASH_CASE)

# Services of the user's systemd , with a stand-in for systemctl.
build/sl-fake-systemctl: tests/session_launcher/fake_systemctl.fsc tests/session_launcher/procs.fsc | build
	$(COMPILE) -I tests $< -o $@

build/session-launcher-units-test: tests/session_launcher/units.fsc tests/session_launcher/procs.fsc | build
	$(COMPILE) -I tests $< -o $@

.PHONY: session-launcher-units-test
session-launcher-units-test: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/build/sl-fake-systemctl" /usr/bin/systemctl
session-launcher-units-test: build/lopix-session-launcher build/sl-fake-session build/sl-fake-server build/sl-fake-systemctl build/session-launcher-units-test
	$(PRIVATE) timeout 90 /build/session-launcher-units-test
