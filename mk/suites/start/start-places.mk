include Makefile

.PHONY: start-places start-places-check
build/start-places-test: tests/start_places/run.fsc $(SHARED_INPUTS) mk/suites/start/start-places.mk | build
	$(COMPILE) $< -o $@
start-places-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/start_places/run.fsc
start-places: build/start-places-test build/lopix-shell build/lopix-open-with build/lopix-wm
	$(PRIVATE) timeout 45 dbus-run-session -- /build/start-places-test
start-places: PRIVATE_EXTRA = --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_DATA_HOME /tmp/data \
	--setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local \
	--setenv XDG_CURRENT_DESKTOP Lopix
