include Makefile

.PHONY: graphics-paths-software graphics-paths-hw graphics-paths-test

graphics-paths-software: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/graphics_paths" /gfx-tests
graphics-paths-software: | build
	$(PRIVATE) timeout 90 python3 /gfx-tests/run_suite.py software

graphics-paths-hw: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/graphics_paths" /gfx-tests --ro-bind /sys /sys --dev-bind /dev/dri/renderD128 /dev/dri/renderD128
graphics-paths-hw: | build
	$(PRIVATE) timeout 90 python3 /gfx-tests/run_suite.py hardware

graphics-paths-test: graphics-paths-software
	@if [ -e /dev/dri/renderD128 ]; then $(MAKE) -f graphics-paths.mk graphics-paths-hw; else echo "SKIP hardware: /dev/dri/renderD128 absent"; fi
