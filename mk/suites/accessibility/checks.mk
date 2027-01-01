include Makefile

# accessibility
ACCESS_INPUTS = $(wildcard tests/accessibility/*.fsc tests/integration/*.fsc src/session/*.fsc) $(SHARED_INPUTS) mk/suites/accessibility/checks.mk

.PHONY: accessibility accessibility-keys accessibility-picture accessibility-reader
build/accessibility-run: tests/accessibility/run.fsc
build/accessibility-keys: tests/accessibility/keys.fsc
build/accessibility-picture: tests/accessibility/picture.fsc
build/accessibility-orca: tests/accessibility/orca.fsc
build/accessibility-run build/accessibility-keys build/accessibility-picture build/accessibility-orca: $(ACCESS_INPUTS) | build
	$(COMPILE) -I tests $(filter tests/accessibility/$(@F:accessibility-%=%).fsc,$^) -o $@
build/reader-tools/orca build/reader-tools/onboard: tests/accessibility/fake_reader.fsc mk/suites/accessibility/checks.mk | build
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

build/accessibility-clock.so: tests/accessibility/clock.fsc mk/suites/accessibility/checks.mk | build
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

# reader-pointer
READER_POINTER_SCENES := orca listener device replay xi
READER_POINTER_CASES := $(addprefix lopix-,$(READER_POINTER_SCENES)) $(addprefix xvfb-,$(READER_POINTER_SCENES))
.PHONY: reader-pointer $(READER_POINTER_CASES)
reader-pointer: $(READER_POINTER_CASES)
build/reader-pointer: tests/reader_pointer/run.fsc $(wildcard tests/integration/*.fsc tests/settings_host/*.fsc tests/settings_flows/*.fsc tests/settings_frame_access/*.fsc tests/response/*.fsc) mk/suites/accessibility/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

$(READER_POINTER_CASES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(filter xvfb-%,$(READER_POINTER_CASES)): PRIVATE_EXTRA += --setenv REFERENCE_X 1
$(filter %-replay,$(READER_POINTER_CASES)): PRIVATE_EXTRA += --setenv NATIVE 1
$(filter %-xi,$(READER_POINTER_CASES)): PRIVATE_EXTRA += --setenv XI 1
$(filter %-device,$(READER_POINTER_CASES)): PRIVATE_EXTRA += --setenv DEVICE 1
$(filter %-orca,$(READER_POINTER_CASES)): PRIVATE_EXTRA += --setenv ORCA 1 \
	$(READER_ENV)
$(READER_POINTER_CASES): build/reader-pointer
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/reader-pointer

# reader
.PHONY: reader
reader: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
reader: PRIVATE_EXTRA += --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv READER_FIXTURE 1 --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages \
	--setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	$(if $(READER_DEBUG),--setenv READER_DEBUG 1) --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
reader: build/reader-run build/lopix-shell build/lopix-wm build/lopix-session build/lopix-settings
	test -n "$(ORCA_ROOT)"
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	$(PRIVATE) timeout 45 dbus-run-session -- /build/reader-run

build/reader-run: tests/reader/run.fsc mk/suites/accessibility/checks.mk $(wildcard tests/integration/*.fsc) tests/response/close.fsc tests/workflows/driver.fsc $(SHARED_INPUTS) $(LIB_INPUTS) | build
	$(CHECKED_TEST)
