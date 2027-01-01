include Makefile

BWRAP ?= /usr/bin/bwrap
XRANDR ?= /usr/bin/xrandr
DBUS_RUN_SESSION ?= /usr/bin/dbus-run-session
TIMEOUT ?= /usr/bin/timeout

build/display-drivers: tests/display_drivers/run.fsc $(SHARED_INPUTS) mk/suites/display/display-drivers.mk | build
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
