# The classic editor. The shipped one has its own suites.
SETTINGS_HOST = legacy
include display-drivers.mk
include tests/settings_display_parity/access.mk

build/display-position: tests/display_position/run.fsc tests/workflows/driver.fsc \
		tests/response/close.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) display-position.mk | build
	$(DISPLAY_COMPILE) $< -o $@
build/display-position: $(DISPLAY_INPUTS) tests/settings_document_references/measure.fsc

.PHONY: display-position display-position-composite display-rate display-rate-composite
display-rate display-rate-composite: POSITION_CASE = --setenv DISPLAY_RATE 1
display-position-composite display-rate-composite: POSITION_CM = --ro-bind "$(abspath $(COMPOSITE))" /composite
display-position display-position-composite display-rate display-rate-composite: all build/display-position
	mkdir -p build/$@-shots
	"$(BWRAP)" --unshare-all --new-session --clearenv --die-with-parent \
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
		--ro-bind "$(XLIBRE)" /Xorg --ro-bind "$(XINIT)" /xinit \
		--ro-bind "$(XRANDR)" /xrandr --ro-bind "$(DBUS_RUN_SESSION)" /dbus-run-session \
		--ro-bind "$(CURDIR)/build" /build --bind "$(CURDIR)/build/$@-shots" /gallery \
		--ro-bind "$(CURDIR)/build/display-position" /probe $(POSITION_CM) $(POSITION_CASE) \
		--ro-bind "$(TIMEOUT)" /timeout -- /timeout 75 /dbus-run-session -- /xinit /probe \
		-- /Xorg :99 -nolisten tcp -novtswitch -sharevts -logfile /tmp/x.log >build/$@-shots/run.log 2>&1
	# xinit can succeed after a failed client. Require the probe result.
	grep -Fx "Position result 0" build/$@-shots/run.log
