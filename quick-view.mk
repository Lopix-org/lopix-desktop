include Makefile

QUICK_VIEW_INPUTS = $(wildcard src/shell/quick_view*.fsc) $(SHARED_INPUTS) quick-view.mk
QUICK_VIEW_TEST_INPUTS = $(wildcard tests/quick_view/*.fsc) $(QUICK_VIEW_INPUTS)

build/quick-view-host: tests/quick_view/host.fsc $(QUICK_VIEW_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/quick-view-observer: tests/quick_view/observer.fsc $(QUICK_VIEW_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/quick-view-test: tests/quick_view/run.fsc $(QUICK_VIEW_TEST_INPUTS) $(wildcard tests/integration/*.fsc) | build
	$(COMPILE) -I tests $< -o $@

QUICK_VIEW_BINS = build/quick-view-host build/quick-view-observer build/quick-view-test

.PHONY: quick-view quick-view-check quick-view-plain quick-view-composite
quick-view-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/quick_view.fsc
	$(COMPILE) -I tests --check tests/quick_view/host.fsc
	$(COMPILE) -I tests --check tests/quick_view/observer.fsc
	$(COMPILE) -I tests --check tests/quick_view/run.fsc

quick-view-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-view" /gallery
quick-view-plain: $(QUICK_VIEW_BINS)
	mkdir -p build/quick-view
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-view-test plain

quick-view-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-view" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
quick-view-composite: $(QUICK_VIEW_BINS)
	mkdir -p build/quick-view
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-view-test composite

quick-view: quick-view-check quick-view-plain quick-view-composite
