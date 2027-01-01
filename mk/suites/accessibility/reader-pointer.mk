include Makefile
READER_POINTER_SCENES := orca listener device replay xi
READER_POINTER_CASES := $(addprefix lopix-,$(READER_POINTER_SCENES)) $(addprefix xvfb-,$(READER_POINTER_SCENES))
.PHONY: reader-pointer $(READER_POINTER_CASES)
reader-pointer: $(READER_POINTER_CASES)
build/reader-pointer: tests/reader_pointer/run.fsc $(wildcard tests/integration/*.fsc tests/settings_host/*.fsc tests/settings_flows/*.fsc tests/settings_frame_access/*.fsc tests/response/*.fsc) mk/suites/accessibility/reader-pointer.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

$(READER_POINTER_CASES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(filter xvfb-%,$(READER_POINTER_CASES)): PRIVATE_EXTRA += --setenv REFERENCE_X 1
$(filter %-replay,$(READER_POINTER_CASES)): PRIVATE_EXTRA += --setenv NATIVE 1
$(filter %-xi,$(READER_POINTER_CASES)): PRIVATE_EXTRA += --setenv XI 1
$(filter %-device,$(READER_POINTER_CASES)): PRIVATE_EXTRA += --setenv DEVICE 1
$(filter %-orca,$(READER_POINTER_CASES)): PRIVATE_EXTRA += --setenv ORCA 1 \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory
$(READER_POINTER_CASES): build/reader-pointer
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/reader-pointer
