include Makefile

.PHONY: settings-frame-access frame-access-native frame-access-composite
settings-frame-access: frame-access-native frame-access-composite
build/frame-access-%: tests/settings_frame_access/%.fsc $(wildcard src/settings/*.fsc tests/settings_frame_access/*.fsc tests/integration/*.fsc tests/response/*.fsc) mk/suites/settings/settings-frame-access.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

frame-access-native frame-access-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
frame-access-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
frame-access-native frame-access-composite: build/frame-access-client build/frame-access-observer build/lopix-wm
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	mkdir -p build/$@
	$(PRIVATE) timeout 65 dbus-run-session -- /build/frame-access-observer
