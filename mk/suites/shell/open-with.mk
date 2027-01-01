include Makefile

.PHONY: open-with-test
build/open-with-test: tests/open_with/run.fsc tests/shortcuts/product.fsc tests/reader/reader.fsc $(SHARED_INPUTS) mk/suites/shell/open-with.mk | build
	$(COMPILE) -I tests/shortcuts -I tests/reader $< -o $@
open-with-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/open-with-gallery" /gallery --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--ro-bind "$(abspath $(COMPOSITE))" /composite --dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
open-with-test: all build/lopix-open-with build/open-with-test build/hang-report
	mkdir -p build/open-with-gallery
	$(call WATCHED,30) /build/open-with-test
	$(call WATCHED,30) /build/open-with-test light
	$(call WATCHED,30) /build/open-with-test compact
	$(call WATCHED,60) /build/open-with-test choices
