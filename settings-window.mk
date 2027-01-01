include Makefile

.PHONY: settings-window settings-repairs
build/window-repairs: $(SETTINGS_INPUTS)
settings-repairs: build/window-repairs
	$(PRIVATE) timeout 30 dbus-run-session -- /build/window-repairs

settings-window: private PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/settings-window" /gallery
settings-window: settings-repairs build/window-client build/window-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/settings-window
	@$(foreach mode,opaque composite,$(foreach scene,graphite silver 800 1024 1366 1920,$(PRIVATE) timeout 60 dbus-run-session -- /build/window-observer $(mode) $(scene) && )) true

build/window-%: tests/settings_window/%.fsc $(wildcard tests/settings_window/*.fsc tests/response/*.fsc tests/workflows/*.fsc tests/integration/*.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-window.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
