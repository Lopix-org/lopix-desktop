include popup-menu.mk
include retirement-trace.mk

retire_cases := $(foreach m,plain composite xcompmgr,$(addsuffix -$(m),retire-graphite-48-100 retire-silver-48-125))
.PHONY: gallery-retirement $(retire_cases)
gallery-retirement: retirement-manager-test $(retire_cases)

# Import the existing scene helpers without a second program entry point.
build/gallery_support.fsc: tests/gallery_scenes/run.fsc gallery-retirement.mk | build
	$(file >$@,$(subst fn main,fn gallery_main,$(file <$<)))

build/gallery-retirement: tests/gallery_retirement/run.fsc build/gallery_support.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS)
	$(COMPILE) -I tests -I build --check $<
	$(COMPILE) -I tests -I build $< -o $@.tmp
	mv $@.tmp $@

retire_manager = $(if $(filter %-xcompmgr,$@),$(XCOMPMGR),$(COMPOSITE))
$(retire_cases): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(abspath $(SHEET))" /sheet --setenv LOPIX_ISOLATED 1 \
	--ro-bind "$(abspath $(retire_manager))" /composite --perms 0700 --dir /tmp/runtime \
	--setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GDK_BACKEND x11 \
	--setenv GSK_RENDERER cairo --setenv LIBGL_ALWAYS_SOFTWARE 1 --setenv TZ UTC
$(retire_cases): all build/lopix-shell build/gallery-retirement
	test -f "$(SHEET)" -a -x "$(SHEET)" -a -f "$(retire_manager)" -a -x "$(retire_manager)"
	mkdir build/$@
	@echo '$@ $(FLAGS) libs=$(LOPIX_LIBS_REV)' >build/$@/trace
	$(FICSHC) --version >>build/$@/trace 2>&1
	@scene=0; manager=0; \
	$(PRIVATE) timeout -k 3 90 dbus-run-session -- /build/gallery-retirement $(subst -, ,$(patsubst retire-%,%,$@)) >>build/$@/trace 2>build/$@/stderr || scene=$$?; \
	echo "scene exit $$scene" >>build/$@/trace; \
	build/retirement-manager build/$@/manager.stderr >>build/$@/trace || manager=$$?; \
	$(if $(TRACE),test ! -f build/$@/manager.trace || build/retirement-manager --explain build/$@/manager.stderr build/$@/manager.trace >>build/$@/trace;) \
	tail -6 build/$@/trace; \
	cat build/$@/stderr build/$@/manager.stderr >&2 && test "$$scene" = 0 && test "$$manager" = 0

$(retire_cases) retire-menu: build/retirement-manager
.PHONY: retirement-manager-test retirement-manager-check
retirement-manager-test: build/retirement-manager
	$< --test

retirement-manager-check: build/retirement-manager
	$< "$(abspath $(MANAGER_LOG))"

# TRACE=1 records xcompmgr's own events, requests and error resources in
# manager.trace. It changes no verdict.
ifneq ($(TRACE),)
trace_env = --setenv MANAGER_TRACE /gallery/manager.trace
$(filter %-xcompmgr,$(retire_cases)) retire-menu: build/manager-trace.so
endif
$(filter %-xcompmgr,$(retire_cases)): PRIVATE_EXTRA += $(trace_env)

# The shared menu of the Shell and the WM below xcompmgr. Every test of
# popup-menu.mk must pass. xcompmgr's messages are shown, not judged.
.PHONY: retire-menu
retire-menu: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(abspath $(XCOMPMGR))" /composite $(trace_env)
retire-menu: build/popup-menu-test build/lopix-locker
	test -f "$(XCOMPMGR)" -a -x "$(XCOMPMGR)"
	mkdir build/$@
	@scene=0; $(PRIVATE) timeout 180 dbus-run-session -- /build/popup-menu-test composite >build/$@/trace 2>build/$@/stderr || scene=$$?; \
	cat build/$@/trace; cat build/$@/stderr >&2; grep '^error ' build/$@/stderr >build/$@/manager.stderr; \
	$(if $(TRACE),build/retirement-manager --explain build/$@/manager.stderr build/$@/manager.trace;) exit $$scene
