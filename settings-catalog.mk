include Makefile

.PHONY: settings-catalog
settings-catalog: build/settings-catalog
	$(PRIVATE) dbus-run-session -- /build/settings-catalog

build/settings-catalog: tests/settings_catalog/run.fsc tests/arch_routes/settings-routes.tsv settings-catalog.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@
