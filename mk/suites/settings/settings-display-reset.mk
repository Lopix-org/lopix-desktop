include Makefile

RESET_SCENES := reset-graphite reset-silver reset-graphite-cm reset-silver-cm
RESET_FIT := $(addprefix fit-,$(RESET_SCENES))
RESET_SCENES += $(RESET_FIT)
.PHONY: settings-display-reset $(RESET_SCENES)
settings-display-reset: $(RESET_SCENES)

build/display-reset-test: tests/settings_display_reset/run.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc) mk/suites/settings/settings-display-reset.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

$(RESET_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(filter %-cm,$(RESET_SCENES)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(filter %silver %silver-cm,$(RESET_SCENES)): PRIVATE_EXTRA += --setenv SILVER 1
$(RESET_FIT): PRIVATE_EXTRA += --setenv FIT 1
$(RESET_SCENES): build/display-reset-test build/lopix-settings build/lopix-wm build/lopix-session build/lopix-shell
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/display-reset-test
