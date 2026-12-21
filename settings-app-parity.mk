include settings-candidate.mk
APP_EDITOR ?= $(NATIVE_SETTINGS)
APP_CASES := settings-app-parity-plain settings-app-parity-composite
.PHONY: settings-app-parity $(APP_CASES)
settings-app-parity: $(APP_CASES)

APP_PROFILE = -I tests/shortcuts -I tests --overlay tests/handler_editor/profile.fsc tests/settings_app_parity/native.fsc
build/settings-app-observer: tests/handler_editor/run.fsc tests/handler_editor/profile.fsc $(wildcard tests/settings_app_parity/*.fsc) tests/settings_frame_access/reader.fsc tests/shortcuts/product.fsc $(SHARED_INPUTS) settings-app-parity.mk | build
	$(COMPILE) $(APP_PROFILE) --check $<
	$(COMPILE) $(APP_PROFILE) $< -o $@

$(APP_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	$(if $(filter-out build/lopix-settings,$(APP_EDITOR)),--ro-bind "$(abspath $(APP_EDITOR))" /build/lopix-settings) \
	$(if $(filter settings-app-parity-composite,$@),--ro-bind "$(abspath $(COMPOSITE))" /composite) \
	--setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
$(APP_CASES): all $(APP_EDITOR) build/settings-app-observer
	mkdir -p build/$@
	$(PRIVATE) timeout 30 dbus-run-session -- /build/settings-app-observer light
	$(PRIVATE) timeout 30 dbus-run-session -- /build/settings-app-observer compact
	$(PRIVATE) timeout 30 dbus-run-session -- /build/settings-app-observer resume
	$(PRIVATE) timeout 30 dbus-run-session -- env HANDLER_PEER=1 /build/settings-app-observer resume
	$(PRIVATE) timeout 30 dbus-run-session -- env HANDLER_REFUSED=1 /build/settings-app-observer resume
	$(PRIVATE) timeout 45 dbus-run-session -- /build/settings-app-observer
	$(PRIVATE) timeout 30 dbus-run-session -- /build/settings-app-observer reveal
	$(PRIVATE) timeout 30 dbus-run-session -- /build/settings-app-observer scaled
