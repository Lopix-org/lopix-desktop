include Makefile

.PHONY: portal-integration-check portal-integration-test
portal-integration-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/portal_integration/probe.fsc

build/app-portal-probe: tests/portal_integration/probe.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

portal-integration-test: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/portal_integration" /portal-tests --ro-bind "$(CURDIR)/session/lopix-portals.conf" /lopix-portals.conf --ro-bind "$(CURDIR)/session/lopix-settings.portal" /lopix-settings.portal
portal-integration-test: portal-integration-check build/app-portal-probe build/lopix-session
	$(PRIVATE) timeout 90 dbus-run-session -- python3 /portal-tests/run_suite.py
