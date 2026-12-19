include Makefile

.PHONY: panel-options
panel-options: PRIVATE_EXTRA = --bind "$(CURDIR)/build/options-gallery" /gallery
panel-options: build/options-test build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/options-gallery
	$(PRIVATE) timeout 60 dbus-run-session -- /build/options-test

build/options-test: tests/panel_options/run.fsc $(wildcard tests/integration/*.fsc) panel-options.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
