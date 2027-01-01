include Makefile

# settings-controller
.PHONY: settings-controller
settings-controller: build/settings-controller build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 60 dbus-run-session -- /build/settings-controller

build/settings-controller: tests/settings_controller/run.fsc $(wildcard tests/arch_routes/* tests/integration/*.fsc src/settings/*.fsc src/session/*.fsc) src/shell/search.fsc mk/suites/settings/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

# settings-default-apps
DEFAULT_APPS_SCENES := default-apps-graphite default-apps-silver-200
.PHONY: settings-default-apps $(DEFAULT_APPS_SCENES)
settings-default-apps: $(DEFAULT_APPS_SCENES)

build/default-apps: tests/settings_default_apps/run.fsc tests/displays/page.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) mk/suites/settings/checks.mk | build
	$(CHECKED_SHORTCUT_TEST)

$(DEFAULT_APPS_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
default-apps-silver-200: PRIVATE_EXTRA += --setenv SILVER 1
$(DEFAULT_APPS_SCENES): build/default-apps build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	rm -f build/$@/failure.png
	$(PRIVATE) timeout 90 dbus-run-session -- /build/default-apps

# settings-desktops
DESKTOP_SCENES := desktops-graphite desktops-silver-200
.PHONY: settings-desktops $(DESKTOP_SCENES)
settings-desktops: $(DESKTOP_SCENES)

build/settings-desktops-run: tests/settings_desktops/run.fsc tests/displays/page.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) mk/suites/settings/checks.mk | build
	$(CHECKED_SHORTCUT_TEST)

$(DESKTOP_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
desktops-silver-200: PRIVATE_EXTRA += --setenv SILVER 1
$(DESKTOP_SCENES): build/settings-desktops-run build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	rm -f build/$@/failure.png
	$(PRIVATE) timeout 90 dbus-run-session -- /build/settings-desktops-run

# settings-display-reset
RESET_SCENES := reset-graphite reset-silver reset-graphite-cm reset-silver-cm
RESET_FIT := $(addprefix fit-,$(RESET_SCENES))
RESET_SCENES += $(RESET_FIT)
.PHONY: settings-display-reset $(RESET_SCENES)
settings-display-reset: $(RESET_SCENES)

build/display-reset-test: tests/settings_display_reset/run.fsc tests/settings_frame_access/reader.fsc tests/settings_flows/native.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc) mk/suites/settings/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_SHORTCUT_TEST)

$(RESET_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	$(READER_ENV) \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(filter %-cm,$(RESET_SCENES)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(filter %silver %silver-cm,$(RESET_SCENES)): PRIVATE_EXTRA += --setenv SILVER 1
$(RESET_FIT): PRIVATE_EXTRA += --setenv FIT 1
$(RESET_SCENES): build/display-reset-test build/lopix-settings build/lopix-wm build/lopix-session build/lopix-shell
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/display-reset-test

# settings-frame
.PHONY: settings-frame frame-native frame-composite
settings-frame: frame-native frame-composite
build/settings-frame: tests/settings_frame/run.fsc src/settings/frame.fsc mk/suites/settings/checks.mk $(SHARED_INPUTS) $(wildcard tests/integration/*.fsc) | build
	$(CHECKED_TEST)

frame-native frame-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
frame-native frame-composite: build/settings-frame build/lopix-wm
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/settings-frame $@

# settings-output-view
VIEW_SCENES := outputs-view-graphite outputs-view-silver-200 outputs-view-large-125 outputs-view-twins
.PHONY: settings-output-view $(VIEW_SCENES)
settings-output-view: $(VIEW_SCENES)

build/outputs-view: tests/settings_output_view/run.fsc tests/displays/page.fsc tests/displays/adaptive.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) mk/suites/settings/checks.mk | build
	$(CHECKED_SHORTCUT_TEST)

$(VIEW_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
# Orca listens in one scene.
outputs-view-graphite: PRIVATE_EXTRA += --setenv VOICE 1 --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share
outputs-view-silver-200: PRIVATE_EXTRA += --setenv SILVER 1 --setenv PERCENT 200
outputs-view-large-125: PRIVATE_EXTRA += --setenv LARGE 1 --setenv PERCENT 125
outputs-view-twins: PRIVATE_EXTRA += --setenv TWINS 1
$(VIEW_SCENES): build/outputs-view build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	rm -f build/$@/orca.log build/$@/failure.png
	$(PRIVATE) timeout 90 dbus-run-session -- /build/outputs-view

# settings-owner
.PHONY: settings-owner
settings-owner: build/settings-owner build/lopix-session
	$(PRIVATE) timeout 25 dbus-run-session -- /build/settings-owner

build/settings-owner: tests/settings_owner/run.fsc tests/integration/process.fsc tests/integration/xlib.fsc mk/suites/settings/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

# settings-recovery
.PHONY: settings-recovery
settings-recovery: build/settings-recovery
	$(PRIVATE) timeout 45 dbus-run-session -- /build/settings-recovery

build/settings-recovery: tests/settings_recovery/run.fsc tests/integration/process.fsc tests/integration/xlib.fsc $(wildcard src/settings/*.fsc src/session/*.fsc) mk/suites/settings/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

# settings-registry
.PHONY: settings-registry
settings-registry: build/settings-registry build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 45 dbus-run-session -- /build/settings-registry

build/settings-registry: tests/settings_registry/run.fsc tests/integration/process.fsc tests/integration/xlib.fsc $(wildcard src/settings/*.fsc src/session/*.fsc) mk/suites/settings/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

# settings-shortcuts
SHORTCUT_SCENES := shortcuts-graphite shortcuts-silver-200
.PHONY: settings-shortcuts $(SHORTCUT_SCENES)
settings-shortcuts: $(SHORTCUT_SCENES)

build/settings-shortcuts-run: tests/settings_shortcuts/run.fsc tests/displays/page.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) mk/suites/settings/checks.mk | build
	$(CHECKED_SHORTCUT_TEST)

$(SHORTCUT_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
shortcuts-silver-200: PRIVATE_EXTRA += --setenv SILVER 1
$(SHORTCUT_SCENES): build/settings-shortcuts-run build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell build/lopix-keys
	mkdir -p build/$@
	rm -f build/$@/failure.png
	$(PRIVATE) timeout 90 dbus-run-session -- /build/settings-shortcuts-run

# settings-startup
build/settings-startup build/settings-no-display: build/settings-%: tests/settings_startup/%.fsc mk/suites/settings/checks.mk $(SHARED_INPUTS) | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

.PHONY: settings-startup
settings-startup: build/lopix-settings build/settings-startup build/settings-no-display
	$(PRIVATE) timeout 20 dbus-run-session -- /build/settings-startup
	$(PRIVATE) timeout 15 dbus-run-session -- /build/settings-no-display

# settings-upgrade
# PREVIOUS is a separately built, pre-switch archive in the same memory mode.
PREVIOUS ?= ../old/build
UPGRADE_CASES := upgrade-opaque upgrade-composite
.PHONY: settings-upgrade $(UPGRADE_CASES)
settings-upgrade: $(UPGRADE_CASES)
$(UPGRADE_CASES): PRIVATE_EXTRA = --ro-bind "$(abspath $(PREVIOUS))" /previous \
    --bind "$(CURDIR)/build/$@" /gallery \
    $(if $(filter upgrade-composite,$@),--ro-bind "$(abspath $(COMPOSITE))" /composite)
$(UPGRADE_CASES): build/upgrade-test build/lopix-wm build/lopix-shell build/lopix-session build/lopix-settings
	mkdir -p build/$@
	sha256sum $(foreach dir,$(PREVIOUS) build,$(addprefix $(dir)/lopix-,session wm shell settings))
	$(PRIVATE) timeout 120 dbus-run-session -- /build/upgrade-test

build/upgrade-test: tests/settings_upgrade/run.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/workflows/*.fsc tests/arch_routes/*.fsc tests/settings_flows/*.fsc src/session/*.fsc) $(SHARED_INPUTS) mk/suites/settings/checks.mk | build
	$(CHECKED_TEST)
