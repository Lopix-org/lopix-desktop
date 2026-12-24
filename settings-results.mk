include Makefile

.PHONY: settings-results
settings-results: build/settings-results
	$(PRIVATE) timeout 60 /build/settings-results

build/settings-results: $(wildcard tests/settings_results/*.fsc src/settings/*.fsc) settings-results.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check tests/settings_results/run.fsc
	$(COMPILE) -I tests tests/settings_results/run.fsc -o $@
