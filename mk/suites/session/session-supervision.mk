include mk/suites/notifications/notifications.mk

build/ss-fake-daemon: tests/session_supervision/fake_daemon.fsc mk/suites/session/session-supervision.mk | build
	$(COMPILE) $< -o $@

$(call test-program,session-supervision-test,session_supervision/run,$(wildcard src/session/*.fsc) $(NOTIFICATION_INPUTS) mk/suites/session/session-supervision.mk)

.PHONY: session-supervision-check session-supervision-test
session-supervision-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/optional_daemons.fsc
	$(COMPILE) --check src/session/supervisor.fsc
	$(COMPILE) --check tests/session_supervision/fake_daemon.fsc
	$(COMPILE) -I tests --check tests/session_supervision/run.fsc

# The fakes stand in for the compositor and power daemon under their real
# names. They live in their own folder, built once, so parallel runs never
# replace or delete a file another run is using.
SS_STAGE = build/ss-stage
SS_SIBLINGS = lopix-session lopix-wm lopix-shell lopix-notifications session-supervision-test

$(SS_STAGE):
	mkdir -p $@
$(addprefix $(SS_STAGE)/,$(SS_SIBLINGS)): $(SS_STAGE)/%: build/% | $(SS_STAGE)
	cp $< $@
$(SS_STAGE)/lopix-composite $(SS_STAGE)/lopix-powerd: build/ss-fake-daemon | $(SS_STAGE)
	cp $< $@

session-supervision-test: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/$(SS_STAGE)" /build
session-supervision-test: session-supervision-check $(addprefix $(SS_STAGE)/,$(SS_SIBLINGS) lopix-composite lopix-powerd)
	$(PRIVATE) timeout 60 dbus-run-session -- /build/session-supervision-test
