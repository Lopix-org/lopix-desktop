# The classic editor. The shipped one has its own suites.
SETTINGS_HOST = legacy
include Makefile

.PHONY: arch-routes arch-routes-check
ROUTE_INPUTS = $(wildcard tests/arch_routes/* src/settings/*.fsc) \
	tests/shortcuts/product.fsc src/shell/search.fsc $(SHARED_INPUTS) arch-routes.mk
ROUTE_COMPILE = $(COMPILE) -I tests -I tests/shortcuts
arch-routes-check: $(LIB_INPUTS)
	$(ROUTE_COMPILE) --check tests/arch_routes/run.fsc
build/arch-routes: tests/arch_routes/run.fsc $(ROUTE_INPUTS) | build
	$(ROUTE_COMPILE) $< -o $@
arch-routes: PRIVATE_EXTRA = --setenv ARCH_ROUTES 1 --bind "$(CURDIR)/build/routes" /evidence
arch-routes: arch-routes-check all build/arch-routes
	mkdir -p build/routes
	$(PRIVATE) timeout 240 dbus-run-session -- /build/arch-routes
