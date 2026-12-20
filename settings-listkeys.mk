include settings-flows.mk
NATIVE_SETTINGS := build/lopix-settings-candidate

LIST_SCENES := listkeys-graphite-plain listkeys-silver-cm listkeys-graphite-cm listkeys-silver-plain
LIST_RELAUNCH := $(addsuffix -relaunch,$(LIST_SCENES))
.PHONY: settings-listkeys-relaunch $(LIST_RELAUNCH)
settings-listkeys-relaunch: $(LIST_RELAUNCH)
.PHONY: settings-listkeys $(LIST_SCENES)
settings-listkeys: $(LIST_SCENES)
build/listkeys: tests/settings_listkeys/run.fsc $(FLOW_INPUTS) tests/settings_action_recovery/text.fsc tests/settings_collection_parity/ui.fsc tests/settings_listkeys/observe.fsc settings-listkeys.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

$(LIST_SCENES) $(LIST_RELAUNCH): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --ro-bind "$(abspath $(NATIVE_SETTINGS))" /build/lopix-settings \
	--bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /reader/usr/share:/tmp/share \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(LIST_SCENES) $(LIST_RELAUNCH): all build/lopix-shell $(NATIVE_SETTINGS) build/listkeys
	mkdir -p build/$@
	rm -f build/$@/orca.log
	$(PRIVATE) timeout 90 dbus-run-session -- /build/listkeys $(subst -, ,$(patsubst listkeys-%,%,$(patsubst %-relaunch,%,$@)))

$(LIST_RELAUNCH): PRIVATE_EXTRA += --setenv LIST_RELAUNCH 1
