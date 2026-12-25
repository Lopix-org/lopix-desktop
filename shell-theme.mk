include Makefile

.PHONY: shell-theme-test
shell-theme-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/shell-theme-gallery" /gallery
shell-theme-test: build/lopix-session build/lopix-wm build/lopix-shell build/shell-theme-test build/hang-report
	mkdir -p build/shell-theme-gallery
	$(call WATCHED,45) /build/shell-theme-test
	$(call WATCHED,45) /build/shell-theme-test narrow

build/shell-theme-test: tests/shell_theme/run.fsc $(wildcard tests/integration/*.fsc) tests/response/close.fsc $(SHARED_INPUTS) shell-theme.mk | build
	$(COMPILE) -I tests $< -o $@
