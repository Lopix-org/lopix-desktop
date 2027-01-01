include Makefile

.PHONY: graphics-paths-software graphics-paths-hw graphics-paths-test

graphics-paths-software: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/graphics_paths" /gfx-tests
graphics-paths-software: | build
	$(PRIVATE) timeout 90 python3 /gfx-tests/run_suite.py software

graphics-paths-hw: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/graphics_paths" /gfx-tests --ro-bind /sys /sys --dev-bind /dev/dri/renderD128 /dev/dri/renderD128
# DANGER: a real graphics card can hang and take the computer down.
# Only by hand, after everything is saved.
I_ACCEPT_THE_CARD_MAY_HANG ?=
graphics-paths-hw: | build
	@test "$(I_ACCEPT_THE_CARD_MAY_HANG)" = 1 || { echo "This uses the real graphics card, which can hang. It runs only with I_ACCEPT_THE_CARD_MAY_HANG=1"; exit 2; }
	$(PRIVATE) timeout 90 python3 /gfx-tests/run_suite.py hardware

graphics-paths-test: graphics-paths-software
