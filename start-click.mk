include Makefile

build/start-click: tests/start_click/run.fsc tests/start_input/grab.fsc tests/integration/xlib.fsc tests/integration/process.fsc $(SHARED_INPUTS) start-click.mk | build
	$(COMPILE) -I tests $< -o $@

CLICK_CASES := $(foreach mode,plain composite,$(addprefix start-click-$(mode)-,burst release painted held))
.PHONY: start-click-probe start-click-all $(CLICK_CASES)
start-click-probe: build/start-click
	$(PRIVATE) timeout 10 dbus-run-session -- /build/start-click plain probe
start-click-all: start-click-probe $(CLICK_CASES)
$(CLICK_CASES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
$(filter start-click-composite-%,$(CLICK_CASES)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(CLICK_CASES): build/start-click build/lopix-shell build/lopix-session build/lopix-wm build/lopix-settings
	mkdir -p build/$@
	$(PRIVATE) timeout 30 dbus-run-session -- /build/start-click $(wordlist 3,4,$(subst -, ,$@))
