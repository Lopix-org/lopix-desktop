include mk/suites/shell/popup-menu.mk
include mk/suites/integration/retirement-trace.mk
include mk/suites/integration/gallery-sheet.mk

retire_cases := $(foreach m,plain composite xcompmgr,$(addsuffix -$(m),retire-graphite-48-100 retire-silver-48-125))
.PHONY: gallery-retirement $(retire_cases)
gallery-retirement: retirement-manager-test $(retire_cases)

# Import the existing scene helpers without a second program entry point.
build/gallery_support.fsc: tests/gallery_scenes/run.fsc mk/suites/integration/gallery-retirement.mk | build
	$(file >$@,$(subst fn main,fn gallery_main,$(file <$<)))

build/gallery-retirement: tests/gallery_retirement/run.fsc build/gallery_support.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS)
	$(COMPILE) -I tests -I build --check $<
	$(COMPILE) -I tests -I build $< -o $@.tmp
	mv $@.tmp $@

# Lopix-Composite and the plain scene must be silent. Every message of xcompmgr
# must be explained by the trace of the same run.
retire_judge = $(if $(filter %-xcompmgr,$@),--explain "$$out/manager.stderr" "$$out/manager.trace","$$out/manager.stderr")
retire_manager = $(if $(filter %-xcompmgr,$@),$(XCOMPMGR),$(COMPOSITE))
$(retire_cases): PRIVATE_EXTRA = --bind "$$out" /gallery \
	--ro-bind "$(abspath $(gallery_sheet))" /sheet --setenv LOPIX_ISOLATED 1 \
	--ro-bind "$(abspath $(retire_manager))" /composite --perms 0700 --dir /tmp/runtime \
	--setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GDK_BACKEND x11 \
	--setenv GSK_RENDERER cairo --setenv LIBGL_ALWAYS_SOFTWARE 1 --setenv TZ UTC
$(retire_cases): all build/lopix-shell build/gallery-retirement $(gallery_sheet)
	test -f "$(gallery_sheet)" -a -x "$(gallery_sheet)" -a -f "$(retire_manager)" -a -x "$(retire_manager)"
	@$(fresh); echo '$@ $(FLAGS) $(sheet_note)' >"$$out/trace"; \
	$(FICSHC) --version >>"$$out/trace" 2>&1; scene=0; manager=0; \
	$(PRIVATE) timeout -k 3 90 dbus-run-session -- /build/gallery-retirement $(subst -, ,$(patsubst retire-%,%,$@)) >>"$$out/trace" 2>"$$out/stderr" || scene=$$?; \
	echo "scene exit $$scene" >>"$$out/trace"; tail -6 "$$out/trace"; \
	build/retirement-manager $(retire_judge) >"$$out/verdict" || manager=$$?; \
	cat "$$out/verdict"; cat "$$out/stderr" "$$out/manager.stderr" >&2 && test "$$scene" = 0 && test "$$manager" = 0

$(retire_cases) retire-menu: build/retirement-manager
.PHONY: retirement-manager-test retirement-manager-check
retirement-manager-test: build/retirement-manager
	$< --test

retirement-manager-check: build/retirement-manager
	$< "$(abspath $(MANAGER_LOG))"

# Every scene below xcompmgr records its events, requests and error resources in
# manager.trace.
trace_env = --setenv MANAGER_TRACE /gallery/manager.trace
$(filter %-xcompmgr,$(retire_cases)) retire-menu: build/manager-trace.so
$(filter %-xcompmgr,$(retire_cases)): PRIVATE_EXTRA += $(trace_env)

# The shared menu of the Shell and the WM below xcompmgr. Every test of
# popup-menu.mk must pass. xcompmgr's messages are shown, not judged.
.PHONY: retire-menu
retire-menu: PRIVATE_EXTRA = --bind "$$out" /gallery \
	--ro-bind "$(abspath $(XCOMPMGR))" /composite $(trace_env)
retire-menu: build/popup-menu-test build/lopix-locker
	test -f "$(XCOMPMGR)" -a -x "$(XCOMPMGR)"
	@$(fresh); scene=0; $(PRIVATE) timeout 180 dbus-run-session -- /build/popup-menu-test composite >"$$out/trace" 2>"$$out/stderr" || scene=$$?; \
	cat "$$out/trace"; cat "$$out/stderr" >&2; grep '^error ' "$$out/stderr" >"$$out/manager.stderr"; \
	build/retirement-manager --explain "$$out/manager.stderr" "$$out/manager.trace"; exit $$scene
