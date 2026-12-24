include settings-app-depart.mk

.PHONY: settings-app-nav
settings-app-nav: build/settings-app-nav build/lopix-session
	$(PRIVATE) timeout 30 dbus-run-session -- /build/settings-app-nav

build/settings-app-nav: tests/settings_app_nav/run.fsc $(wildcard tests/integration/*.fsc src/settings/*.fsc) settings-app-nav.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

# A read that ends while Help is open or a button is held keeps both.
.PHONY: app-nav-close app-nav-help app-nav-press
app-nav-close app-nav-help app-nav-press: private PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--setenv XDG_CONFIG_HOME /tmp/home/.config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
app-nav-help app-nav-press: PRIVATE_EXTRA += --setenv HOLD 1
app-nav-press: PRIVATE_EXTRA += --setenv PRESS 1
app-nav-close app-nav-help app-nav-press: build/lopix-wm build/lopix-settings build/app-depart build/app-nav-close-observer
	mkdir -p build/$@
	$(PRIVATE) timeout 20 dbus-run-session -- /build/app-nav-close-observer

build/app-nav-close-observer: tests/settings_app_nav/close.fsc build/app-depart settings-app-nav.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@
