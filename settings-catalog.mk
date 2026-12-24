include Makefile

.PHONY: settings-catalog
settings-catalog: build/settings-catalog
	$(PRIVATE) dbus-run-session -- /build/settings-catalog

build/settings-catalog: $(wildcard tests/settings_catalog/*.fsc src/settings/*.fsc) tests/arch_routes/settings-routes.tsv settings-catalog.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check tests/settings_catalog/run.fsc
	$(COMPILE) -I tests tests/settings_catalog/run.fsc -o $@
