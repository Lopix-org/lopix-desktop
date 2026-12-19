.PHONY: display-profiles-check display-profiles-integration display-profiles-composite
display-profiles-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/main.fsc
	$(COMPILE) --check tests/display_profiles/run.fsc
build/display-profiles-test: tests/display_profiles/run.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) display-profiles.mk | build
	$(COMPILE) $< -o $@
display-profiles-integration: build/lopix-session build/display-profiles-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/display-profiles-test
display-profiles-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
display-profiles-composite: build/lopix-session build/display-profiles-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/display-profiles-test composite
