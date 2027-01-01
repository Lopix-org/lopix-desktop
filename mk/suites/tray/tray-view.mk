include Makefile

TRAY_VIEW_INPUTS = $(wildcard src/shell/tray_view*.fsc) $(SHARED_INPUTS) mk/suites/tray/tray-view.mk
TRAY_VIEW_TEST_INPUTS = $(wildcard tests/tray_view/*.fsc) $(TRAY_VIEW_INPUTS)

$(call test-program,tray-view-fixture,tray_view/fixture,mk/suites/tray/tray-view.mk)

$(call test-program,tray-view-host,tray_view/host,$(TRAY_VIEW_INPUTS))

$(call test-program,tray-view-observer,tray_view/observer,$(TRAY_VIEW_INPUTS))

$(call test-program,tray-view-test,tray_view/run,$(TRAY_VIEW_TEST_INPUTS) $(wildcard tests/integration/*.fsc))

TRAY_VIEW_BINS = build/tray-view-fixture build/tray-view-host build/tray-view-observer build/tray-view-test

.PHONY: tray-view tray-view-check tray-view-plain tray-view-composite
tray-view-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/tray_view.fsc
	$(COMPILE) -I tests --check tests/tray_view/fixture.fsc
	$(COMPILE) -I tests --check tests/tray_view/host.fsc
	$(COMPILE) -I tests --check tests/tray_view/observer.fsc
	$(COMPILE) -I tests --check tests/tray_view/run.fsc

tray-view-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-view" /gallery
tray-view-plain: $(TRAY_VIEW_BINS)
	mkdir -p build/tray-view
	$(PRIVATE) timeout 180 dbus-run-session -- /build/tray-view-test plain

tray-view-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/tray-view" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
tray-view-composite: $(TRAY_VIEW_BINS)
	mkdir -p build/tray-view
	$(PRIVATE) timeout 180 dbus-run-session -- /build/tray-view-test composite

tray-view: tray-view-check tray-view-plain tray-view-composite
