include Makefile

# Measures only: how long the first window of a new session waits for its
# focus, with the system font cache, without it, and without it 3 s later.
.PHONY: wm-fonts wm-fonts-warm wm-fonts-cold wm-fonts-later
wm-fonts: wm-fonts-warm wm-fonts-cold wm-fonts-later
build/wm-fonts: tests/wm_fonts/run.fsc tests/integration/xlib.fsc tests/integration/process.fsc wm-fonts.mk Makefile | build
	$(COMPILE) -I tests $< -o $@
wm-fonts-cold wm-fonts-later: PRIVATE_EXTRA = --tmpfs /var/cache/fontconfig
wm-fonts-warm wm-fonts-cold wm-fonts-later: build/wm-fonts build/lopix-wm build/lopix-session build/lopix-shell
	for i in 1 2 3 4 5; do $(PRIVATE) timeout 40 dbus-run-session -- /build/wm-fonts $(filter later,$(subst -, ,$@)); done
