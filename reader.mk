# The classic editor. The shipped one has its own suites.
SETTINGS_HOST = legacy
include Makefile

.PHONY: reader reader-composite
reader-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
reader reader-composite: PRIVATE_EXTRA += --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv READER_FIXTURE 1 --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages \
	--setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	$(if $(READER_DEBUG),--setenv READER_DEBUG 1) --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
reader reader-composite: build/reader-run build/lopix-shell build/lopix-wm build/lopix-session build/lopix-settings
	test -n "$(ORCA_ROOT)"
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	$(PRIVATE) timeout 45 dbus-run-session -- /build/reader-run

build/reader-run: tests/reader/run.fsc reader.mk $(wildcard tests/integration/*.fsc) tests/response/close.fsc tests/workflows/driver.fsc $(SHARED_INPUTS) $(LIB_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
