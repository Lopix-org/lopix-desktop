include Makefile

.PHONY: capacity capacity-composite capacity-all
build/capacity: tests/capacity/run.fsc build/capacity_qa.fsc tests/capacity/sample.fsc tests/capacity/resources.fsc tests/integration/xlib.fsc capacity.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests -I build $< -o $@

capacity-all: capacity capacity-composite
capacity-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
capacity capacity-composite: PRIVATE_EXTRA += --perms 0700 --dir /tmp/runtime \
	--setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GDK_BACKEND x11 \
	--setenv GSK_RENDERER cairo --setenv QT_QPA_PLATFORM xcb \
	--setenv MOZ_ENABLE_WAYLAND 0 --setenv LIBGL_ALWAYS_SOFTWARE 1
capacity capacity-composite: build/capacity build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout -k 3 100 dbus-run-session -- /build/capacity $@

# Imported main functions compete for the process entry point in 26.3.3.1.
build/capacity_qa.fsc: tests/workflows/run.fsc capacity.mk | build
	sed 's/^fn main(/fn workflows_main(/' $< > $@
