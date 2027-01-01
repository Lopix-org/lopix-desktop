include mk/suites/notifications/notifications.mk
include mk/suites/session/power-daemon.mk

build/lopix-session-short: $(SESSION_INPUTS) tests/session_restart/restart_short.fsc mk/suites/session/restart-policy.mk | build
	$(COMPILE) --overlay src/session/restart.fsc tests/session_restart/restart_short.fsc $< -o $@

$(call test-program,session-restart-real-test,session_restart/real,$(wildcard src/session/*.fsc) mk/suites/session/restart-policy.mk)

.PHONY: restart-policy-check restart-real-test
restart-policy-check: $(LIB_INPUTS)
	@test "$$(grep -v '^const ST[A-Z]*_NS = ' src/session/restart.fsc)" = "$$(grep -v '^const ST[A-Z]*_NS = ' tests/session_restart/restart_short.fsc)" || { \
		echo "restart_short.fsc differs from restart.fsc beyond its times" >&2; exit 1; }
	$(COMPILE) --check src/session/restart.fsc
	$(COMPILE) -I tests --check tests/session_restart/real.fsc

# One private session for each case, so that they run side by side. The folder
# has the real programs, whatever another suite has put into build.
RESTART_STAGE := build/restart-stage
RESTART_CASES := $(addprefix restart-real-,spread required optional starts slow hung)
RESTART_PROGRAMS := $(addprefix $(RESTART_STAGE)/,lopix-session-short lopix-session lopix-wm lopix-shell lopix-notifications lopix-powerd session-restart-real-test lopix-composite)
$(RESTART_STAGE)/%: build/%
	@if test -f build/ss-fake-daemon && cmp -s $< build/ss-fake-daemon; then \
		echo "restart-real-test refuses fake $<" >&2; exit 1; fi
	@mkdir -p $(@D) && cp -f $< $@
$(RESTART_STAGE)/lopix-composite: $(COMPOSITE)
	@mkdir -p $(@D) && cp -f "$(COMPOSITE)" $@
.PHONY: $(RESTART_CASES)
restart-real-test: $(RESTART_CASES)
$(RESTART_CASES): private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/$(RESTART_STAGE)" /build
$(RESTART_CASES): restart-real-%: restart-policy-check $(RESTART_PROGRAMS)
	$(PRIVATE) timeout 60 dbus-run-session -- /build/session-restart-real-test $*

$(call test-program,restart-channel-test,session_restart/channels,$(wildcard tests/live/*.fsc tests/integration/*.fsc) mk/suites/session/restart-policy.mk)

# The session starts every program it finds, so none may still be in the making.
.PHONY: restart-channel-test
restart-channel-test: restart-policy-check build/lopix-session-short build/lopix-wm build/lopix-shell build/lopix-notifications build/lopix-powerd build/restart-channel-test
	$(COMPILE) -I tests --check tests/session_restart/channels.fsc
	$(PRIVATE) timeout 80 dbus-run-session -- /build/restart-channel-test
