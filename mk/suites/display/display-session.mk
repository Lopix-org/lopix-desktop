.PHONY: display-session-check display-session-integration
display-session-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/main.fsc
	$(COMPILE) --check tests/display_session/run.fsc
build/display-session-test: tests/display_session/run.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/suites/display/display-session.mk | build
	$(COMPILE) $< -o $@
display-session-integration: build/lopix-session build/display-session-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/display-session-test
