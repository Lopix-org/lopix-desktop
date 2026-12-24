# This suite drives the classic editor.
SETTINGS_HOST = legacy
include Makefile

# Even parity over scheme, thickness, scale and compositor.
SCENES := graphite-48-100-opaque graphite-48-125-cm graphite-36-100-cm graphite-36-125-opaque \
          silver-48-100-cm silver-48-125-opaque silver-36-100-opaque silver-36-125-cm
SCENE_TARGETS := $(addprefix scene-,$(SCENES))
.PHONY: arch-scenes $(SCENE_TARGETS)
arch-scenes: $(SCENE_TARGETS)

build/arch-scenes: tests/arch_scenes/run.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) arch-scenes.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

$(SCENE_TARGETS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite --perms 0700 --dir /tmp/runtime \
	--setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GDK_BACKEND x11 \
	--setenv GSK_RENDERER cairo --setenv LIBGL_ALWAYS_SOFTWARE 1 --setenv TZ UTC
$(SCENE_TARGETS): all build/lopix-shell build/arch-scenes
	mkdir -p build/$@
	@echo '$@ $(FLAGS) libs=$(LOPIX_LIBS_REV)' >build/$@/trace
	$(FICSHC) --version >>build/$@/trace 2>&1
	$(PRIVATE) timeout -k 3 75 dbus-run-session -- /build/arch-scenes $(subst -, ,$(patsubst scene-%,%,$@)) >>build/$@/trace
	@tail -1 build/$@/trace
