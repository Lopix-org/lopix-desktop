include Makefile

.PHONY: settings-reveal
settings-reveal: build/settings-reveal
	$(PRIVATE) timeout 30 dbus-run-session -- /build/settings-reveal

build/settings-reveal: tests/settings_reveal/run.fsc $(wildcard src/settings/*.fsc) $(SHARED_INPUTS) settings-reveal.mk | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@
