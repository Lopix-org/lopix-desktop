include Makefile

build/start-view-test: tests/start_view/run.fsc src/shell/start_view.fsc $(SHARED_INPUTS) start-view.mk | build
	$(COMPILE) $< -o $@

.PHONY: start-view start-view-matrix start-view-strict start-view-full
start-view: build/start-view-test
	$(PRIVATE) timeout 30 /build/start-view-test
start-view-strict: build/start-view-test
	$(PRIVATE) timeout 30 /build/start-view-test
start-view-full: build/start-view-test
	$(PRIVATE) timeout 30 /build/start-view-test
start-view-matrix:
	$(MAKE) -j1 -f start-view.mk -B start-view
	$(MAKE) -j1 -f start-view.mk -B FLAGS='-O2 --memory=strict' start-view-strict
	$(MAKE) -j1 -f start-view.mk -B FLAGS='-O2 --memory=full --no-proof-elision -g1' start-view-full
