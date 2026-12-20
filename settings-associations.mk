include Makefile

.PHONY: settings-associations
settings-associations: build/settings-associations build/lopix-session
	$(PRIVATE) timeout 45 dbus-run-session -- /build/settings-associations

build/settings-associations: tests/settings_associations/run.fsc $(wildcard tests/settings_associations/*.fsc tests/integration/*.fsc src/settings/*.fsc) settings-associations.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
