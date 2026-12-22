include Makefile

QUICK_HOST_INPUTS = $(wildcard src/shell/quick_host*.fsc) \
	src/shell/quick_view.fsc src/shell/quick_order.fsc src/shell/quick_accessibility.fsc src/shell/quick_power.fsc \
	$(SHARED_INPUTS) quick-host.mk
QUICK_HOST_TEST_INPUTS = $(wildcard tests/quick_host/*.fsc) $(QUICK_HOST_INPUTS)

build/quick-host-host: tests/quick_host/host.fsc $(QUICK_HOST_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/quick-host-test: tests/quick_host/run.fsc $(QUICK_HOST_TEST_INPUTS) \
	$(wildcard tests/integration/*.fsc) | build
	$(COMPILE) -I tests $< -o $@

QUICK_HOST_BINS = build/quick-host-host build/quick-host-test build/lopix-session

.PHONY: quick-host quick-host-check
quick-host-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/quick_host.fsc
	$(COMPILE) -I tests --check tests/quick_host/host.fsc
	$(COMPILE) -I tests --check tests/quick_host/run.fsc

quick-host: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-host" /gallery
quick-host: quick-host-check $(QUICK_HOST_BINS)
	mkdir -p build/quick-host
	$(PRIVATE) timeout 240 dbus-run-session -- /build/quick-host-test
