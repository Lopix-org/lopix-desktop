include Makefile

.PHONY: settings-frame-access frame-access-native frame-access-composite
settings-frame-access: frame-access-native frame-access-composite
build/frame-access-%: tests/settings_frame_access/%.fsc $(wildcard src/settings/*.fsc tests/settings_frame_access/*.fsc tests/integration/*.fsc tests/response/*.fsc) mk/suites/settings/settings-frame-access.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

frame-access-native frame-access-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	$(READER_ENV) \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
frame-access-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
frame-access-native frame-access-composite: build/frame-access-client build/frame-access-observer build/lopix-wm
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	mkdir -p build/$@
	$(PRIVATE) timeout 65 dbus-run-session -- /build/frame-access-observer
