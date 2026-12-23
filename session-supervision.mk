include notifications.mk

build/ss-fake-daemon: tests/session_supervision/fake_daemon.fsc session-supervision.mk | build
	$(COMPILE) $< -o $@

build/session-supervision-test: tests/session_supervision/run.fsc $(wildcard src/session/*.fsc) $(NOTIFICATION_INPUTS) session-supervision.mk | build
	$(COMPILE) -I tests $< -o $@

.PHONY: session-supervision-check session-supervision-test
session-supervision-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/optional_daemons.fsc
	$(COMPILE) --check src/session/supervisor.fsc
	$(COMPILE) --check tests/session_supervision/fake_daemon.fsc
	$(COMPILE) -I tests --check tests/session_supervision/run.fsc

session-supervision-test: session-supervision-check build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/ss-fake-daemon build/session-supervision-test
	cp -f build/ss-fake-daemon build/lopix-composite
	cp -f build/ss-fake-daemon build/lopix-powerd
	$(PRIVATE) timeout 60 dbus-run-session -- /build/session-supervision-test; status=$$?; rm -f build/lopix-composite build/lopix-powerd; exit $$status
