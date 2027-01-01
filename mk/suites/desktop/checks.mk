include Makefile

# desktop-setup
DESKTOP_SETUP_INPUTS = $(wildcard src/session/*.fsc src/settings/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/checks.mk

.PHONY: desktop-setup-check desktop-setup-test desktop-setup-shell
desktop-setup-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/setup.fsc
	$(COMPILE) --check src/session/setup_service.fsc
	$(COMPILE) --check src/settings/setups.fsc

build/desktop-setup-test: $(wildcard tests/desktop_setup/*.fsc tests/integration/*.fsc) $(DESKTOP_SETUP_INPUTS) | build
	$(COMPILE) -I tests --check tests/desktop_setup/run.fsc
	$(COMPILE) -I tests tests/desktop_setup/run.fsc -o $@

desktop-setup-test: desktop-setup-check build/lopix-session build/desktop-setup-test
	$(PRIVATE) timeout 240 dbus-run-session -- /build/desktop-setup-test

# The same requests with a window manager, a Shell and a keyboard.
desktop-setup-shell: build/lopix-session build/lopix-wm build/lopix-shell build/desktop-setup-test
	$(PRIVATE) timeout 90 dbus-run-session -- /build/desktop-setup-test shell

# dock-placement
.PHONY: dock-placement
dock-placement: PRIVATE_EXTRA = --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv QT_QPA_PLATFORM xcb --setenv LIBGL_ALWAYS_SOFTWARE 1
dock-placement: build/dock-placement-test build/lopix-shell build/lopix-wm
	$(PRIVATE) timeout 40 dbus-run-session -- /build/dock-placement-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/dock-placement-test plain handoff

build/dock-placement-test: tests/dock_placement/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) mk/suites/desktop/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

# edit-session
EDIT_SESSION_INPUTS = $(wildcard src/shell/*.fsc src/session/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/checks.mk

.PHONY: edit-session-check edit-session-test
edit-session-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/edit_session.fsc
	$(COMPILE) --check src/session/taskbar_edit.fsc

build/edit-session-test: $(wildcard tests/edit_session/*.fsc) $(EDIT_SESSION_INPUTS) | build
	$(COMPILE) -I tests tests/edit_session/run.fsc -o $@

edit-session-test: edit-session-check build/lopix-session build/edit-session-test
	$(PRIVATE) timeout 120 dbus-run-session -- /build/edit-session-test

# finder
# lopix-finder, the names of the files of the user. The test makes its own folders.
# The measurements are with a million names.
$(call test-program,finder-million,finder/million,tests/finder/desk.fsc src/shared/find_files.fsc mk/suites/desktop/checks.mk)

.PHONY: finder-million finder-million-flat
finder-million finder-million-flat: build/lopix-finder build/finder-million
	$(PRIVATE) timeout 200 dbus-run-session -- /build/finder-million $(if $(filter %-flat,$@),flat)

# i18n-layout
.PHONY: i18n-layout-check i18n-layout-test
build/i18n-session: tests/i18n_layout/session.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

build/i18n-layout: tests/i18n_layout/run.fsc $(wildcard src/settings/*.fsc src/settings/modules/*.fsc src/session/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/checks.mk | build
	$(CHECKED_TEST)

i18n-layout-check: build/i18n-layout

i18n-layout-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/i18n-layout-gallery" /gallery
i18n-layout-test: build/i18n-session build/i18n-layout
	mkdir -p build/i18n-layout-gallery
	$(PRIVATE) timeout 60 dbus-run-session -- /build/i18n-layout

# layout
.PHONY: layout-test
layout-test: build/lopix-session build/layout-test
	$(PRIVATE) timeout 120 dbus-run-session -- /build/layout-test

$(call test-program,layout-test,layout/run,$(wildcard tests/layout/*.fsc) tests/integration/old_layout.fsc src/shell/panel.fsc mk/suites/desktop/checks.mk)

# live-edit
.PHONY: live-edit-test
live-edit-test: build/live-edit-test build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 150 dbus-run-session -- /build/live-edit-test

build/live-edit-test: tests/live_edit/run.fsc $(wildcard tests/integration/*.fsc tests/desktop_setup/*.fsc) tests/live/harness.fsc tests/settings_frame_access/reader.fsc mk/suites/desktop/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

# panels
.PHONY: panels
panels: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
panels: build/panels-test build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 45 dbus-run-session -- /build/panels-test composite
	$(PRIVATE) timeout 45 dbus-run-session -- /build/panels-test nine

build/panels-test: tests/panels/run.fsc $(wildcard tests/integration/*.fsc) mk/suites/desktop/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

# personalization
build/personalization-test: tests/personalization/run.fsc $(wildcard tests/integration/*.fsc) mk/suites/desktop/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

GESTURES := gesture-restore gesture-edit gesture-replace gesture-painted gesture-held gesture-ahead gesture-rapid gesture-other gesture-unread
.PHONY: gestures $(GESTURES)
gestures: $(GESTURES)
$(GESTURES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
$(GESTURES): all build/lopix-shell build/personalization-test
	mkdir -p build/$@
	$(PRIVATE) timeout 30 dbus-run-session -- /build/personalization-test $@

# places
.PHONY: places-test
build/places-test: tests/places/run.fsc tests/shortcuts/product.fsc $(SHARED_INPUTS) mk/suites/desktop/checks.mk | build
	$(COMPILE) -I tests/shortcuts $< -o $@
places-test places-missing: PRIVATE_EXTRA = --bind "$(CURDIR)/build/places-gallery" /gallery --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--ro-bind "$(abspath $(COMPOSITE))" /composite --dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
places-test: places-missing
places-test places-missing: all build/places-test
places-test:
	mkdir -p build/places-gallery
	$(PRIVATE) timeout 30 dbus-run-session -- /build/places-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/places-test light

# Present a sibling directory that genuinely lacks the helper.
.PHONY: places-missing
places-missing: PRIVATE_EXTRA += --tmpfs /build $(foreach f,lopix-session lopix-shell lopix-wm lopix-settings places-test,--ro-bind "$(CURDIR)/build/$(f)" /build/$(f))
places-missing:
	mkdir -p build/places-gallery
	$(PRIVATE) timeout 30 dbus-run-session -- /build/places-test light missing

# shortcuts
.PHONY: shortcuts-check shortcuts-test
shortcuts-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/shortcuts/run.fsc
build/shortcuts-test: tests/shortcuts/run.fsc $(wildcard tests/shortcuts/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/checks.mk | build
	$(COMPILE) $< -o $@
shortcuts-test: shortcuts-check build/shortcuts-test build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	$(PRIVATE) timeout 25 /build/shortcuts-test
	$(PRIVATE) timeout 35 dbus-run-session -- /build/shortcuts-test live

# theme-publish
.PHONY: theme-publish-check theme-publish-test
theme-publish-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/theme_publish/run.fsc
	$(COMPILE) --check src/session/app_appearance.fsc
	$(COMPILE) --check src/shared/xsettings.fsc
	$(COMPILE) --check src/shared/appearance_portal.fsc

# Without the icons of Lopix, which this computer may have installed.
LOPIX_ICONS := $(wildcard /usr/share/icons/Lopix)
theme-publish-test: PRIVATE_EXTRA = $(if $(LOPIX_ICONS),--tmpfs $(LOPIX_ICONS)) --setenv GDK_BACKEND x11 --setenv GSETTINGS_BACKEND memory --setenv NO_AT_BRIDGE 1 --setenv LOPIX_APPEARANCE_PORTAL 1
theme-publish-test: theme-publish-check build/lopix-session build/theme-publish-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/theme-publish-test

build/theme-publish-test: tests/theme_publish/run.fsc tests/integration/xlib.fsc src/session/app_appearance.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/checks.mk | build
	$(CHECKED_TEST)

# theme-session
.PHONY: theme-session-test
theme-session-test: all build/theme-session-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/theme-session-test

build/theme-session-test: tests/theme_session/run.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/checks.mk | build
	$(CHECKED_TEST)

# theme
.PHONY: theme-test
theme-test: build/lopix-session build/theme-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/theme-test

build/theme-test: tests/theme/run.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/checks.mk | build
	$(COMPILE) $< -o $@

# widget-session
.PHONY: widget-session-test
widget-session-test: build/lopix-session build/widget-session-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/widget-session-test

build/widget-session-test: tests/widget_session/run.fsc mk/suites/desktop/checks.mk $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

# widget-slots
.PHONY: widget-slots-test
widget-slots-test: build/lopix-session build/widget-slots-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/widget-slots-test

build/widget-slots-test: tests/widget_slots/run.fsc $(wildcard tests/widget_slots/*.fsc) mk/suites/desktop/checks.mk $(SHELL_INPUTS) | build
	$(CHECKED_TEST)
