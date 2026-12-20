include settings-candidate.mk

build/route-access: tests/settings_route_access/run.fsc $(wildcard tests/settings_route_access/*.fsc tests/settings_flows/*.fsc tests/arch_routes/* tests/settings_frame_access/reader.fsc tests/integration/*.fsc tests/response/*.fsc tests/shortcuts/product.fsc tests/workflows/driver.fsc) $(SHARED_INPUTS) settings-route-access.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

ACCESS_SCENES := $(foreach scheme,graphite silver,$(foreach scale,100 125,$(addprefix access-$(scheme)-$(scale)-,plain cm)))
ACCESS_PATHS := access-direct access-filter access-start
ACCESS_RUNS := $(ACCESS_PATHS) access-dual access-explicit access-speech access-search access-cli $(ACCESS_SCENES)
.PHONY: settings-route-access access-routes $(ACCESS_RUNS)
settings-route-access: $(ACCESS_RUNS)
access-routes: $(ACCESS_PATHS)
$(ACCESS_RUNS): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite \
	--ro-bind "$(CURDIR)/build/lopix-settings-candidate" /build/lopix-settings --bind "$(CURDIR)/build/$@" /gallery
access-dual: PRIVATE_EXTRA += --dir /var/lib/xkb --tmpfs /etc/X11 --tmpfs /usr/share/X11/xorg.conf.d \
	--dir /etc/X11/xorg.conf.d --ro-bind "$(CURDIR)/tests/display_drivers/dummy.conf" /etc/X11/xorg.conf \
	--tmpfs /usr/lib/xorg/modules/xlibre-25/drivers \
	--ro-bind "$(DUMMY_DRIVERS)/dummy_drv.so" /usr/lib/xorg/modules/xlibre-25/drivers/dummy_drv.so
access-speech access-search access-cli: PRIVATE_EXTRA += \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(ACCESS_RUNS): all build/lopix-settings-candidate build/route-access
	mkdir -p build/$@
	rm -f build/$@/orca.log build/$@/actions.log build/$@/bus.log
	$(PRIVATE) timeout 240 dbus-run-session -- /build/route-access $(subst -, ,$(patsubst access-%,%,$@))
