include Makefile

retire_cases := $(foreach m,plain composite xcompmgr,$(addsuffix -$(m),retire-graphite-48-100 retire-silver-48-125))
.PHONY: gallery-retirement $(retire_cases)
gallery-retirement: $(retire_cases)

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
	mkdir -p build/$@
	@echo '$@ $(FLAGS) libs=$(LOPIX_LIBS_REV)' >build/$@/trace
	$(FICSHC) --version >>build/$@/trace 2>&1
	$(PRIVATE) timeout -k 3 90 dbus-run-session -- /build/gallery-retirement $(subst -, ,$(patsubst retire-%,%,$@)) >>build/$@/trace 2>build/$@/stderr
	@tail -1 build/$@/trace
	@cat build/$@/stderr build/$@/manager.stderr >&2
