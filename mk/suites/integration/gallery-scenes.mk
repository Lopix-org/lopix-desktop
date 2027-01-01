include Makefile
include mk/suites/integration/gallery-sheet.mk

# Even parity over scheme, thickness, scale and compositor.
SCENES := graphite-48-100-opaque graphite-48-125-cm graphite-36-100-cm graphite-36-125-opaque \
          silver-48-100-cm silver-48-125-opaque silver-36-100-opaque silver-36-125-cm

GALLERY_TARGETS := $(addprefix gallery-,$(SCENES))
.PHONY: gallery-scenes $(GALLERY_TARGETS)
gallery-scenes: $(GALLERY_TARGETS)

build/gallery-scenes: tests/gallery_scenes/run.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) mk/suites/integration/gallery-scenes.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@.tmp
	mv $@.tmp $@

$(GALLERY_TARGETS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(abspath $(gallery_sheet))" /sheet --setenv LOPIX_ISOLATED 1 \
	--ro-bind "$(abspath $(COMPOSITE))" /composite --perms 0700 --dir /tmp/runtime \
	--setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GDK_BACKEND x11 \
	--setenv GSK_RENDERER cairo --setenv LIBGL_ALWAYS_SOFTWARE 1 --setenv TZ UTC
$(GALLERY_TARGETS): all build/lopix-shell build/gallery-scenes $(gallery_sheet)
	test -f "$(gallery_sheet)" -a -x "$(gallery_sheet)"
	mkdir -p build/$@
	@echo '$@ $(FLAGS) $(sheet_note)' >build/$@/trace
	$(FICSHC) --version >>build/$@/trace 2>&1
	$(PRIVATE) timeout -k 3 120 dbus-run-session -- /build/gallery-scenes $(subst -, ,$(patsubst gallery-%,%,$@)) >>build/$@/trace
	@tail -1 build/$@/trace
