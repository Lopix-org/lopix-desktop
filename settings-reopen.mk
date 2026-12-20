include settings-listkeys.mk

build/reopen: tests/settings_reopen/run.fsc tests/settings_route_access/trace.fsc $(FLOW_INPUTS) settings-reopen.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

$(LIST_RELAUNCH): build/reopen
$(LIST_RELAUNCH): PRIVATE_EXTRA += --ro-bind "$(CURDIR)/build/listkeys" /original --ro-bind "$(CURDIR)/build/reopen" /build/listkeys

build/button build/control build/publisher build/boundary: build/%: tests/settings_reopen/%.fsc tests/settings_reopen/tree.fsc tests/settings_collection_parity/ui.fsc tests/settings_route_access/trace.fsc $(FLOW_INPUTS) settings-reopen.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

REOPEN_CONTROLS := reopen-gtk reopen-shift reopen-stress reopen-index reopen-pair reopen-early
.PHONY: $(REOPEN_CONTROLS)
reopen-stress reopen-index: build/lopix-settings-candidate
$(REOPEN_CONTROLS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
reopen-stress: PRIVATE_EXTRA += --setenv REOPEN_STRESS 1 --ro-bind "$(CURDIR)/build/lopix-settings-candidate" /build/lopix-settings
reopen-index: PRIVATE_EXTRA += --setenv REOPEN_INDEX 1 --ro-bind "$(CURDIR)/build/lopix-settings-candidate" /build/lopix-settings
reopen-pair reopen-early: build/publisher
reopen-pair reopen-early: PRIVATE_EXTRA += --setenv REOPEN_PAIR 1
reopen-early: PRIVATE_EXTRA += --setenv REOPEN_EARLY 1
reopen-shift: PRIVATE_EXTRA += --setenv REOPEN_SHIFT 1
reopen-gtk reopen-shift: build/button
$(REOPEN_CONTROLS): all build/control
	mkdir -p build/$@
	rm -f build/$@/orca.log build/$@/bus.log
	$(PRIVATE) timeout 90 dbus-run-session -- /build/control

.PHONY: reopen-boundary
reopen-boundary: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(CURDIR)/build/lopix-settings-candidate" /build/lopix-settings
reopen-boundary: all build/boundary build/lopix-settings-candidate
	mkdir -p build/$@
	$(PRIVATE) timeout 30 dbus-run-session -- /build/boundary
