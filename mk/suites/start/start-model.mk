include Makefile

START_MODEL_SOURCES := $(wildcard src/shell/catalog.fsc src/shell/art.fsc src/shell/pins.fsc src/shell/start_categories.fsc src/shell/start_recent.fsc src/shell/search.fsc src/shell/start_view.fsc)
build/start-model-test: tests/start_model/run.fsc src/shell/start_model.fsc $(START_MODEL_SOURCES) mk/suites/start/start-model.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check src/shell/start_model.fsc
	$(COMPILE) --check tests/start_model/run.fsc
	$(COMPILE) -I tests tests/start_model/run.fsc -o $@

.PHONY: start-model start-model-check start-model-matrix
start-model-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/start_model.fsc
	$(COMPILE) --check tests/start_model/run.fsc

start-model: build/start-model-test
	$(PRIVATE) timeout 180 dbus-run-session -- /build/start-model-test

start-model-matrix:
	$(MAKE) LOPIX_SERIAL=1 -f mk/suites/start/start-model.mk -B start-model
	$(MAKE) LOPIX_SERIAL=1 -f mk/suites/start/start-model.mk -B FLAGS='-O2 --memory=strict' start-model
	$(MAKE) LOPIX_SERIAL=1 -f mk/suites/start/start-model.mk -B FLAGS='-O2 --memory=full --no-proof-elision -g1' start-model

# Disposable negative control; must exit nonzero on the failed assertion.
start-model-control: build/start-model-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/start-model-test failing-control
