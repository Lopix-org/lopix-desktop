include Makefile

.PHONY: wm-theme-test
wm-theme-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/wm-theme" /gallery
wm-theme-test: build/wm-theme-test build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/wm-theme
	$(PRIVATE) timeout 35 dbus-run-session -- /build/wm-theme-test

build/wm-theme-test: tests/wm_theme/run.fsc tests/shortcuts/product.fsc mk/suites/wm/wm-theme.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests/shortcuts --check $<
	$(COMPILE) -I tests/shortcuts $< -o $@
