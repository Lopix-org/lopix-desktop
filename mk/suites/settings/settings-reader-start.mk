include mk/suites/settings/settings-candidate.mk

build/reader-button: tests/settings_reopen/button.fsc mk/suites/settings/settings-reader-start.mk | build
	$(COMPILE) $< -o $@

build/reader-start: tests/settings_reader_start/run.fsc tests/settings_reopen/start_row.fsc $(wildcard tests/settings_journey/startup.fsc tests/settings_host/*.fsc tests/settings_frame_access/*.fsc tests/settings_route_access/trace.fsc tests/integration/*.fsc tests/workflows/*.fsc tests/settings_flows/*.fsc tests/response/*.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-reader-start.mk | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

START_ROWS := start-desktop start-gtk pair-desktop pair-gtk
.PHONY: $(START_ROWS) reader-start-build
reader-start-build: build/lopix-settings build/lopix-wm build/lopix-session build/lopix-shell $(NATIVE_SETTINGS) build/reader-button build/reader-start

$(START_ROWS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	$(NATIVE_BIND) \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv GDK_BACKEND x11 --setenv GSK_RENDERER cairo --setenv LIBGL_ALWAYS_SOFTWARE 1 --setenv TZ UTC
start-gtk pair-gtk: PRIVATE_EXTRA += --setenv GTK_CONTROL 1
$(START_ROWS): reader-start-build
	rm -rf build/$@
	mkdir -p build/$@
	$(PRIVATE) timeout -k 3 45 dbus-run-session -- /build/reader-start >build/$@/stdout 2>build/$@/stderr
