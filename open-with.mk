include Makefile

build/lopix-open-with: src/shell/open_with/main.fsc src/shell/open_with/chooser.fsc src/settings/apps.fsc src/settings/placement.fsc $(SHARED_INPUTS) open-with.mk | build
	$(COMPILE) $< -o $@

.PHONY: open-with-test
build/open-with-test: tests/open_with/run.fsc tests/shortcuts/product.fsc $(SHARED_INPUTS) open-with.mk | build
	$(COMPILE) -I tests/shortcuts $< -o $@
open-with-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/open-with-gallery" /gallery --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--ro-bind "$(abspath $(COMPOSITE))" /composite --dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
open-with-test: all build/lopix-open-with build/open-with-test
	mkdir -p build/open-with-gallery
	$(PRIVATE) timeout 30 dbus-run-session -- /build/open-with-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/open-with-test light
	$(PRIVATE) timeout 30 dbus-run-session -- /build/open-with-test compact
