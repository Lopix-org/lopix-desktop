include settings-host.mk
ENTRY := $(foreach case,keys names types stock stocknames stocktypes,$(addprefix entry-$(case)-,graphite silver))
.PHONY: settings-entry $(ENTRY)
settings-entry: $(ENTRY)

build/entry-observer: tests/settings_entry/observer.fsc $(wildcard tests/settings_entry/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc) settings-entry.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

$(ENTRY): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv XDG_DATA_HOME /tmp/data --setenv $(word 2,$(subst -, ,$@)) 1
$(filter %silver,$(ENTRY)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(ENTRY): build/entry-observer build/lopix-settings-candidate all build/lopix-shell
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/entry-observer
