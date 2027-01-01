include Makefile

.PHONY: handler-session-test
build/handler-session-test: tests/handler_session/run.fsc $(SHARED_INPUTS) mk/suites/services/handler-session.mk | build
	$(COMPILE) $< -o $@
handler-session-test: PRIVATE_EXTRA = --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
handler-session-test: build/lopix-session build/handler-session-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/handler-session-test
