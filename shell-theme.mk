include Makefile

.PHONY: shell-theme-test
shell-theme-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/shell-theme-gallery" /gallery
shell-theme-test: build/lopix-session build/lopix-wm build/lopix-shell build/shell-theme-test
	mkdir -p build/shell-theme-gallery
	$(PRIVATE) timeout 45 dbus-run-session -- /build/shell-theme-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/shell-theme-test narrow

build/shell-theme-test: tests/shell_theme/run.fsc tests/integration/layout_seed.fsc $(SHARED_INPUTS) shell-theme.mk | build
	$(COMPILE) -I tests $< -o $@
