include Makefile

.PHONY: places-test
build/places-test: tests/places/run.fsc tests/shortcuts/product.fsc $(SHARED_INPUTS) mk/suites/desktop/places.mk | build
	$(COMPILE) -I tests/shortcuts $< -o $@
places-test places-missing: PRIVATE_EXTRA = --bind "$(CURDIR)/build/places-gallery" /gallery --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--ro-bind "$(abspath $(COMPOSITE))" /composite --dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
places-test: places-missing
places-test places-missing: all build/places-test
places-test:
	mkdir -p build/places-gallery
	$(PRIVATE) timeout 30 dbus-run-session -- /build/places-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/places-test light

# Present a sibling directory that genuinely lacks the helper.
.PHONY: places-missing
places-missing: PRIVATE_EXTRA += --tmpfs /build $(foreach f,lopix-session lopix-shell lopix-wm lopix-settings places-test,--ro-bind "$(CURDIR)/build/$(f)" /build/$(f))
places-missing:
	mkdir -p build/places-gallery
	$(PRIVATE) timeout 30 dbus-run-session -- /build/places-test light missing
