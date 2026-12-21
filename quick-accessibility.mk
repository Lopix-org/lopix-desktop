include Makefile

QUICK_ACCESSIBILITY_INPUTS = src/shell/quick_accessibility.fsc $(wildcard src/shell/quick_view*.fsc) $(SHARED_INPUTS) quick-accessibility.mk

build/quick-accessibility-fixture: tests/quick_accessibility/fixture.fsc $(SHARED_INPUTS) $(wildcard src/session/*.fsc) quick-accessibility.mk | build
	$(COMPILE) --check tests/quick_accessibility/fixture.fsc
	$(COMPILE) tests/quick_accessibility/fixture.fsc -o $@

build/quick-accessibility-run: tests/quick_accessibility/run.fsc $(QUICK_ACCESSIBILITY_INPUTS) | build
	$(COMPILE) --check src/shell/quick_accessibility.fsc
	$(COMPILE) --check tests/quick_accessibility/fixture.fsc
	$(COMPILE) -I tests --check tests/quick_accessibility/run.fsc
	$(COMPILE) -I tests tests/quick_accessibility/run.fsc -o $@

.PHONY: quick-accessibility-check quick-accessibility-test
quick-accessibility-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/quick_accessibility.fsc
	$(COMPILE) --check tests/quick_accessibility/fixture.fsc
	$(COMPILE) -I tests --check tests/quick_accessibility/run.fsc

quick-accessibility-test: quick-accessibility-check build/lopix-session build/quick-accessibility-fixture build/quick-accessibility-run
	$(PRIVATE) timeout 90 dbus-run-session -- /build/quick-accessibility-run
