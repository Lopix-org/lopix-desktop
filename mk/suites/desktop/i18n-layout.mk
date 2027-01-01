include Makefile

.PHONY: i18n-layout-check i18n-layout-test
build/i18n-session: tests/i18n_layout/session.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

build/i18n-layout: tests/i18n_layout/run.fsc $(wildcard src/settings/*.fsc src/settings/modules/*.fsc src/session/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/i18n-layout.mk | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

i18n-layout-check: build/i18n-layout

i18n-layout-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/i18n-layout-gallery" /gallery
i18n-layout-test: build/i18n-session build/i18n-layout
	mkdir -p build/i18n-layout-gallery
	$(PRIVATE) timeout 60 dbus-run-session -- /build/i18n-layout
