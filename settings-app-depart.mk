include Makefile

DEPART_CASES := $(foreach scheme,graphite silver,$(foreach scene,plain composite,$(addprefix depart-$(scheme)-$(scene)-,responsive switchready cancel switchcancel pointer current switch)))
.PHONY: settings-app-depart $(DEPART_CASES)
settings-app-depart: $(DEPART_CASES)

build/app-depart: tests/settings_app_depart/run.fsc $(wildcard tests/settings_app_depart/*.fsc tests/settings_route_access/target.fsc tests/settings_collection_parity/ui.fsc tests/settings_flows/*.fsc tests/arch_routes/*.fsc tests/settings_frame_access/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/shortcuts/product.fsc tests/workflows/driver.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-app-depart.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

$(DEPART_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	$(if $(findstring -composite-,$@),--ro-bind "$(abspath $(COMPOSITE))" /composite) \
	--setenv XDG_CONFIG_HOME /tmp/home/.config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
$(DEPART_CASES): build/lopix-wm build/lopix-settings build/app-depart
	mkdir -p build/$@
	$(PRIVATE) timeout 20 dbus-run-session -- /build/app-depart $(subst -, ,$(patsubst depart-%,%,$@))
