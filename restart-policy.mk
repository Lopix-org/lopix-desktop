include notifications.mk
include power-daemon.mk

build/restart-policy-test: tests/session_restart/run.fsc src/session/restart.fsc restart-policy.mk | build
	$(COMPILE) $< -o $@

build/lopix-session-short: src/session/main.fsc tests/session_restart/restart_short.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) restart-policy.mk | build
	$(COMPILE) --overlay src/session/restart.fsc tests/session_restart/restart_short.fsc $< -o $@

build/session-restart-real-test: tests/session_restart/real.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) restart-policy.mk | build
	$(COMPILE) -I tests $< -o $@

.PHONY: restart-policy-check restart-policy-test restart-real-test
restart-policy-check: $(LIB_INPUTS)
	@test "$$(grep -v '^const ST[A-Z]*_NS = ' src/session/restart.fsc)" = "$$(grep -v '^const ST[A-Z]*_NS = ' tests/session_restart/restart_short.fsc)" || { \
		echo "restart_short.fsc differs from restart.fsc beyond its times" >&2; exit 1; }
	$(COMPILE) --check src/session/restart.fsc
	$(COMPILE) --check tests/session_restart/run.fsc
	$(COMPILE) -I tests --check tests/session_restart/real.fsc

restart-policy-test: restart-policy-check build/restart-policy-test
	build/restart-policy-test

restart-real-test: restart-policy-check build/lopix-session-short build/lopix-session build/lopix-wm build/lopix-shell build/lopix-notifications build/lopix-powerd build/session-restart-real-test
	@if test -f build/ss-fake-daemon && cmp -s build/lopix-powerd build/ss-fake-daemon; then \
		echo "restart-real-test refuses fake build/lopix-powerd" >&2; exit 1; fi
	cp -f "$(COMPOSITE)" build/lopix-composite
	$(PRIVATE) timeout 240 dbus-run-session -- /build/session-restart-real-test; status=$$?; rm -f build/lopix-composite; exit $$status

build/restart-channel-test: tests/session_restart/channels.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc) $(SHARED_INPUTS) restart-policy.mk | build
	$(COMPILE) -I tests $< -o $@

.PHONY: restart-channel-test
restart-channel-test: restart-policy-check build/lopix-session-short build/lopix-wm build/lopix-shell build/lopix-notifications build/restart-channel-test
	$(COMPILE) -I tests --check tests/session_restart/channels.fsc
	$(PRIVATE) timeout 80 dbus-run-session -- /build/restart-channel-test
