include Makefile

.PHONY: handlers-test
build/handlers-test: tests/handlers/run.fsc $(wildcard tests/handlers/*.fsc src/session/handlers*.fsc) $(SHARED_INPUTS) mk/suites/services/handlers.mk | build
	$(COMPILE) $< -o $@
handlers-test: PRIVATE_EXTRA = --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local
handlers-test: build/handlers-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/handlers-test
