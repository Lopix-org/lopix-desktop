include Makefile

# fullscreen
.PHONY: fullscreen fullscreen-plain fullscreen-composite
fullscreen: fullscreen-plain fullscreen-composite
fullscreen-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
fullscreen-plain fullscreen-composite: build/fullscreen-test build/lopix-wm
	$(PRIVATE) timeout 40 dbus-run-session -- /build/fullscreen-test $@

build/fullscreen-test: tests/fullscreen/run.fsc $(wildcard tests/integration/*.fsc) mk/suites/wm/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

# snap-keys
.PHONY: snap-keys snap-keys-plain
snap-keys: snap-keys-plain
snap-keys-plain calendar-plain: build/snap-keys-test build/lopix-wm build/lopix-session build/lopix-shell
	$(PRIVATE) timeout 40 dbus-run-session -- /build/snap-keys-test $@

build/snap-keys-test: tests/snap_keys/run.fsc $(wildcard tests/integration/*.fsc) mk/suites/wm/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

.PHONY: snap-calendar calendar-plain
snap-calendar: calendar-plain
calendar-plain: PRIVATE_EXTRA += --setenv SNAP_CALENDAR 1 --setenv GDK_BACKEND x11 --setenv GTK_USE_PORTAL 0

# window-title
.PHONY: window-title-test
build/window-title-test: tests/window_title/run.fsc $(wildcard tests/integration/*.fsc src/shell/*.fsc) $(WM) mk/suites/wm/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)
window-title-test: build/window-title-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/window-title-test

# wm-caption-edges
WCE_INPUTS = src/wm/frame.fsc tests/wm_caption_edges/run.fsc mk/suites/wm/checks.mk $(SHARED_INPUTS)

.PHONY: wm-caption-edges-check wm-caption-edges-plain wm-caption-edges-composite wm-caption-edges-test
wm-caption-edges-check: $(LIB_INPUTS)
	$(COMPILE) --check src/wm/frame.fsc
	$(COMPILE) -I tests --check tests/wm_caption_edges/run.fsc

$(call test-program,wm-caption-edges-test,wm_caption_edges/run,$(WCE_INPUTS))

wm-caption-edges-plain: wm-caption-edges-check build/lopix-wm build/wm-caption-edges-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/wm-caption-edges-test

wm-caption-edges-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
wm-caption-edges-composite: wm-caption-edges-check build/lopix-wm build/wm-caption-edges-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/wm-caption-edges-test composite

wm-caption-edges-test: wm-caption-edges-plain wm-caption-edges-composite

# wm-ewmh
.PHONY: wm-ewmh-check wm-ewmh-test
build/wm-ewmh-test: tests/wm_ewmh/run.fsc $(wildcard tests/wm_ewmh/*.fsc tests/integration/*.fsc) mk/suites/wm/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

wm-ewmh-check: build/wm-ewmh-test
wm-ewmh-test: build/wm-ewmh-test build/lopix-wm
	$(PRIVATE) timeout 40 dbus-run-session -- /build/wm-ewmh-test

# wm-fonts
# Measures only: how long the first window of a new session waits for its
# focus, with the system font cache, without it, and without it 3 s later.
.PHONY: wm-fonts wm-fonts-warm wm-fonts-cold wm-fonts-later
wm-fonts: wm-fonts-warm wm-fonts-cold wm-fonts-later
$(call test-program,wm-fonts,wm_fonts/run,tests/integration/xlib.fsc tests/integration/process.fsc mk/suites/wm/checks.mk Makefile)
wm-fonts-cold wm-fonts-later: PRIVATE_EXTRA = --tmpfs /var/cache/fontconfig
wm-fonts-warm wm-fonts-cold wm-fonts-later: build/wm-fonts build/lopix-wm build/lopix-session build/lopix-shell
	for i in 1 2 3 4 5; do $(PRIVATE) timeout 40 dbus-run-session -- /build/wm-fonts $(filter later,$(subst -, ,$@)); done

# wm-rules
.PHONY: wm-rules-check wm-rules-plain wm-rules-composite wm-rules-test
wm-rules-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/wm_rules/run.fsc

$(call test-program,wm-rules-test,wm_rules/run,$(wildcard tests/integration/*.fsc) mk/suites/wm/checks.mk)

wm-rules-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
wm-rules-plain wm-rules-composite: wm-rules-check build/wm-rules-test build/lopix-wm
	$(PRIVATE) timeout 120 dbus-run-session -- /build/wm-rules-test

wm-rules-test: wm-rules-plain wm-rules-composite

# wm-theme
.PHONY: wm-theme-test
wm-theme-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/wm-theme" /gallery
wm-theme-test: build/wm-theme-test build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/wm-theme
	$(PRIVATE) timeout 35 dbus-run-session -- /build/wm-theme-test

build/wm-theme-test: tests/wm_theme/run.fsc tests/shortcuts/product.fsc mk/suites/wm/checks.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests/shortcuts --check $<
	$(COMPILE) -I tests/shortcuts $< -o $@

# wm-zones
.PHONY: wm-zones-check wm-zones-plain wm-zones-composite wm-zones-test
wm-zones-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/wm_zones/run.fsc

$(call test-program,wm-zones-test,wm_zones/run,$(wildcard tests/integration/*.fsc) mk/suites/wm/checks.mk)

wm-zones-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
wm-zones-plain wm-zones-composite: wm-zones-check build/wm-zones-test build/lopix-wm
	$(PRIVATE) timeout 120 dbus-run-session -- /build/wm-zones-test

wm-zones-test: wm-zones-plain wm-zones-composite

# workspace-session
.PHONY: workspace-session
workspace-session: build/workspace-session-test build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 40 dbus-run-session -- /build/workspace-session-test

build/workspace-session-test: tests/workspace_session/run.fsc tests/integration/xlib.fsc $(SHARED_INPUTS) mk/suites/wm/checks.mk | build
	$(CHECKED_TEST)

# workspace-shell
.PHONY: workspace-shell
workspace-shell: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-gallery" /gallery
workspace-shell: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
workspace-shell: all build/lopix-shell build/workspace-shell-test
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 50 dbus-run-session -- /build/workspace-shell-test composite

build/workspace-shell-test: tests/workspace_shell/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) mk/suites/wm/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

.PHONY: workspace-shell-diag workspace-shell-diag-composite workspace-shell-diag-transient workspace-shell-diag-transient-composite workspace-shell-diag-persistent workspace-shell-diag-persistent-composite
workspace-shell-diag: DIAG_MODE := delayed
workspace-shell-diag-composite: DIAG_MODE := delayed-composite
workspace-shell-diag-transient: DIAG_MODE := transient
workspace-shell-diag-transient-composite: DIAG_MODE := transient-composite
workspace-shell-diag-persistent: DIAG_MODE := persistent
workspace-shell-diag-persistent-composite: DIAG_MODE := persistent-composite
workspace-shell-diag workspace-shell-diag-composite workspace-shell-diag-transient workspace-shell-diag-transient-composite workspace-shell-diag-persistent workspace-shell-diag-persistent-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@-gallery" /gallery
workspace-shell-diag-composite workspace-shell-diag-transient-composite workspace-shell-diag-persistent-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
workspace-shell-diag workspace-shell-diag-composite workspace-shell-diag-transient workspace-shell-diag-transient-composite workspace-shell-diag-persistent workspace-shell-diag-persistent-composite: all build/lopix-shell build/workspace-shell-diag
	mkdir -p build/$@-gallery
	$(PRIVATE) timeout 50 dbus-run-session -- /build/workspace-shell-diag $(DIAG_MODE)

build/workspace-shell-diag: tests/workspace_shell/diagnostic.fsc $(wildcard tests/integration/*.fsc) mk/suites/wm/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

# workspaces
.PHONY: workspaces workspaces-plain workspaces-touch
workspaces: workspaces-plain workspaces-touch
workspaces-plain: build/workspaces build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 40 dbus-run-session -- /build/workspaces $@

build/workspaces: tests/workspaces/run.fsc tests/integration/xlib.fsc tests/workflows/driver.fsc $(SHARED_INPUTS) mk/suites/wm/checks.mk | build
	$(CHECKED_TEST)

# Swipes and the display of a touchscreen.
workspaces-touch: build/touch-live build/touch-server build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 60 dbus-run-session -- /build/touch-live
$(call test-program,touch-live,touch_input/live,tests/integration/xlib.fsc tests/workflows/driver.fsc mk/suites/wm/checks.mk)
