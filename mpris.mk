include Makefile

.PHONY: mpris-check mpris-test
mpris-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/mpris/run.fsc
	$(COMPILE) -I tests --check tests/mpris/fixture.fsc

build/mpris-fixture: tests/mpris/fixture.fsc mpris.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/mpris-test: tests/mpris/run.fsc mpris.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

mpris-test: mpris-check build/mpris-fixture build/mpris-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/mpris-test
