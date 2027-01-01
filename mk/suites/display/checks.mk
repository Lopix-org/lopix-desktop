include Makefile

# display-dock
.PHONY: display-dock-check display-dock-test
build/display-dock-test: tests/display_dock/run.fsc src/session/display_profiles.fsc $(wildcard tests/integration/*.fsc) mk/suites/display/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

display-dock-check: build/display-dock-test build/lopix-wm build/lopix-shell build/lopix-session
display-dock-test: display-dock-check
	$(PRIVATE) timeout 60 dbus-run-session -- /build/display-dock-test

# display-drivers
BWRAP ?= /usr/bin/bwrap
XRANDR ?= /usr/bin/xrandr
DBUS_RUN_SESSION ?= /usr/bin/dbus-run-session
TIMEOUT ?= /usr/bin/timeout

build/display-drivers: tests/display_drivers/run.fsc $(SHARED_INPUTS) mk/suites/display/checks.mk | build
	$(COMPILE) $< -o $@

.PHONY: display-drivers
display-drivers: build/display-drivers build/lopix-session
	build/display-drivers run "$(BWRAP)" --unshare-all --new-session --clearenv --die-with-parent \
		--ro-bind /usr /usr --ro-bind /etc /etc --dev /dev --proc /proc \
		--symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib64 /lib64 \
		--tmpfs /tmp --perms 1777 --dir /tmp/.X11-unix --dir /tmp/home \
		--perms 0700 --dir /tmp/run --dir /var/lib/xkb --chdir /tmp \
		--setenv XDG_RUNTIME_DIR /tmp/run --setenv LANG C.UTF-8 \
		--setenv HOME /tmp/home --setenv PATH /usr/bin:/bin \
		--tmpfs /etc/X11 --tmpfs /usr/share/X11/xorg.conf.d --dir /etc/X11/xorg.conf.d \
		--ro-bind "$(CURDIR)/tests/display_drivers/dummy.conf" /etc/X11/xorg.conf \
		--tmpfs /usr/lib/xorg/modules/xlibre-25/drivers \
		--ro-bind "$(DUMMY_DRIVERS)/dummy_drv.so" /usr/lib/xorg/modules/xlibre-25/drivers/dummy_drv.so \
		--ro-bind "$(XLIBRE)" /Xorg --ro-bind "$(XINIT)" /xinit --ro-bind "$(XEPHYR)" /Xephyr \
		--ro-bind "$(XRANDR)" /xrandr --ro-bind "$(DBUS_RUN_SESSION)" /dbus-run-session \
		--ro-bind "$(TIMEOUT)" /timeout --ro-bind "$(CURDIR)/build/lopix-session" /session \
		--ro-bind "$(CURDIR)/build/display-drivers" /probe -- /timeout 20 /dbus-run-session -- /xinit /probe

# display-trial
# The session takes back a display change on its own. Two monitors.
.PHONY: display-trial
build/display-trial-test: tests/display_trial/run.fsc tests/displays/adaptive.fsc $(wildcard tests/integration/*.fsc) tests/live/harness.fsc mk/suites/display/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)
display-trial: build/display-trial-test build/lopix-session build/lopix-wm build/lopix-shell
display-trial:
	$(PRIVATE) timeout 120 dbus-run-session -- /build/display-trial-test

# graphics-paths
.PHONY: graphics-paths-software graphics-paths-hw graphics-paths-test

graphics-paths-software: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/graphics_paths" /gfx-tests
graphics-paths-software: | build
	$(PRIVATE) timeout 90 python3 /gfx-tests/run_suite.py software

graphics-paths-hw: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/graphics_paths" /gfx-tests --ro-bind /sys /sys --dev-bind /dev/dri/renderD128 /dev/dri/renderD128
# DANGER: a real graphics card can hang and take the computer down.
# Only by hand, after everything is saved.
I_ACCEPT_THE_CARD_MAY_HANG ?=
graphics-paths-hw: | build
	@test "$(I_ACCEPT_THE_CARD_MAY_HANG)" = 1 || { echo "This uses the real graphics card, which can hang. It runs only with I_ACCEPT_THE_CARD_MAY_HANG=1"; exit 2; }
	$(PRIVATE) timeout 90 python3 /gfx-tests/run_suite.py hardware

graphics-paths-test: graphics-paths-software

# monitors
MONITOR_CASES := monitors-two monitors-three monitors-walls
.PHONY: monitors $(MONITOR_CASES)
monitors: $(MONITOR_CASES)
$(MONITOR_CASES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(MONITOR_CASES): build/lopix-wm build/lopix-shell
monitors-two: build/monitor-test
	$(PRIVATE) timeout 45 dbus-run-session -- /build/monitor-test
monitors-three: build/monitor-test build/lopix-screenshot
	$(PRIVATE) timeout 45 dbus-run-session -- /build/monitor-test three
# The wallpaper, from Session to the screen.
monitors-walls: build/monitor-walls build/lopix-session
	$(PRIVATE) timeout 60 dbus-run-session -- /build/monitor-walls

build/monitor-test: tests/monitors/run.fsc $(wildcard tests/integration/*.fsc) mk/suites/display/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)
$(call test-program,monitor-walls,monitors/walls,$(wildcard tests/integration/*.fsc) mk/suites/display/checks.mk)
