include Makefile

ACCESS_INPUTS = $(wildcard tests/accessibility/*.fsc tests/integration/*.fsc src/session/*.fsc) $(SHARED_INPUTS) mk/suites/accessibility/accessibility.mk

.PHONY: accessibility accessibility-keys accessibility-picture accessibility-reader
build/accessibility-run: tests/accessibility/run.fsc
build/accessibility-keys: tests/accessibility/keys.fsc
build/accessibility-picture: tests/accessibility/picture.fsc
build/accessibility-orca: tests/accessibility/orca.fsc
build/accessibility-run build/accessibility-keys build/accessibility-picture build/accessibility-orca: $(ACCESS_INPUTS) | build
	$(COMPILE) -I tests $(filter tests/accessibility/$(@F:accessibility-%=%).fsc,$^) -o $@
build/reader-tools/orca build/reader-tools/onboard: tests/accessibility/fake_reader.fsc mk/suites/accessibility/accessibility.mk | build
	mkdir -p $(@D)
	$(COMPILE) $< -o $@

# The settings, the screen reader and the on-screen keyboard (stand-ins) and the pointer.
accessibility: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/build/reader-tools" /tools
accessibility: build/accessibility-run build/reader-tools/orca build/reader-tools/onboard build/lopix-session build/lopix-wm
	$(PRIVATE) timeout 120 dbus-run-session -- /build/accessibility-run

# Sticky, slow and bounce keys, on the Lopix server and on Xvfb.
accessibility-keys: build/accessibility-keys build/lopix-session
	$(PRIVATE) timeout 90 dbus-run-session -- /build/accessibility-keys lopix
	$(PRIVATE) timeout 90 dbus-run-session -- /build/accessibility-keys xvfb

build/accessibility-clock.so: tests/accessibility/clock.fsc mk/suites/accessibility/accessibility.mk | build
	$(COMPILE) --shared $< -o $@

# Night light. The clock of the Session is set just before the end of a minute.
accessibility-picture: build/accessibility-picture build/accessibility-clock.so build/lopix-session
	$(PRIVATE) timeout 60 dbus-run-session -- /build/accessibility-picture

# With the real Orca from ORCA_ROOT, as in reader.mk.
accessibility-reader: private PRIVATE_EXTRA = --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages \
	--setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
accessibility-reader: build/accessibility-orca build/lopix-session
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	$(PRIVATE) timeout 120 dbus-run-session -- /build/accessibility-orca
