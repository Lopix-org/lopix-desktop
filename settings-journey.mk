include settings-candidate.mk

# Complementary pairs cover all binary factors with each manager.
JOURNEYS := journey-graphite-48-100-plain-orca journey-silver-36-125-plain-off \
 journey-graphite-36-125-cm-orca journey-silver-48-100-cm-off \
 journey-graphite-36-100-xcompmgr-off journey-silver-48-125-xcompmgr-orca
KEY_JOURNEYS := journey-graphite-48-100-plain-orca-keys journey-silver-36-125-plain-orca-keys \
 journey-silver-48-100-cm-off-keys
.NOTPARALLEL:
.PHONY: settings-journey journey-keyboard $(JOURNEYS) $(KEY_JOURNEYS)
journey-keyboard: $(KEY_JOURNEYS)
settings-journey: journey-sources $(JOURNEYS) journey-keyboard
.PHONY: journey-sources
journey-sources:
	$(MAKE) -f settings-panel-sources.mk settings-panel-sources

build/journey: tests/settings_journey/run.fsc $(wildcard tests/arch_routes/* tests/shortcuts/product.fsc tests/settings_journey/*.fsc tests/arch_accent/*.fsc tests/settings_flows/*.fsc tests/settings_host/*.fsc tests/settings_frame_access/*.fsc tests/settings_route_access/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/workflows/*.fsc) settings-journey.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

$(JOURNEYS) $(KEY_JOURNEYS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(CURDIR)/build/lopix-settings-candidate" /build/lopix-settings \
	--ro-bind "$(abspath $(COMPOSITE))" /composite --ro-bind "$(abspath $(XCOMPMGR))" /manager \
	--ro-bind "$(ORCA_ROOT)" /reader --setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv GDK_BACKEND x11 --setenv GSK_RENDERER cairo --setenv LIBGL_ALWAYS_SOFTWARE 1 --setenv TZ UTC
$(JOURNEYS) $(KEY_JOURNEYS): all build/journey-manager build/journey-document build/lopix-shell build/lopix-settings-candidate build/journey
	test -x "$(XCOMPMGR)" -a -x "$(COMPOSITE)" -a -x "$(ORCA_ROOT)/usr/bin/orca"
	mkdir -p build/$@
	@echo '$@ $(FLAGS) libs=$(LOPIX_LIBS_REV)' >build/$@/trace
	$(FICSHC) --version >>build/$@/trace 2>&1
	sha256sum "$(SERVER)" "$(COMPOSITE)" "$(XCOMPMGR)" build/lopix-settings-candidate >>build/$@/trace
	@scene=0; manager=0; \
	$(PRIVATE) timeout -k 3 120 dbus-run-session -- /build/journey $(subst -, ,$(patsubst journey-%,%,$@)) >>build/$@/trace 2>build/$@/stderr || scene=$$?; \
	echo "scene exit $$scene" >>build/$@/trace; \
	if test "$(findstring -plain-,$@)" = ""; then build/journey-manager build/$@/manager.stderr >>build/$@/trace || manager=$$?; cat build/$@/manager.stderr >&2; fi; \
	cat build/$@/stderr >&2; tail -4 build/$@/trace; test "$$scene" = 0 && test "$$manager" = 0

build/journey-document: tests/settings_journey/document.fsc tests/xsettings/client.fsc tests/integration/xlib.fsc $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/journey-manager: tests/gallery_retirement/manager.fsc | build
	$(COMPILE) $< -o $@
