include notifications.mk
include power-daemon.mk

build/restart-policy-test: tests/session_restart/run.fsc src/session/restart.fsc restart-policy.mk | build
	$(COMPILE) $< -o $@

build/lopix-session-short: src/session/main.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) restart-policy.mk | build
	$(COMPILE) --overlay src/session/restart.fsc tests/session_restart/restart_short.fsc $< -o $@

build/session-restart-real-test: tests/session_restart/real.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) restart-policy.mk | build
	$(COMPILE) -I tests $< -o $@

.PHONY: restart-policy-check restart-policy-test restart-real-test
restart-policy-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/restart.fsc
	$(COMPILE) --check tests/session_restart/run.fsc
	$(COMPILE) --check tests/session_restart/real.fsc

restart-policy-test: restart-policy-check build/restart-policy-test
	build/restart-policy-test

restart-real-test: restart-policy-check build/lopix-session-short build/lopix-wm build/lopix-shell build/lopix-notifications build/lopix-powerd build/session-restart-real-test
	cp -f "$(COMPOSITE)" build/lopix-composite
	$(PRIVATE) timeout 180 dbus-run-session -- /build/session-restart-real-test
