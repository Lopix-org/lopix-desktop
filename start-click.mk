include Makefile

build/start-click: tests/start_click/run.fsc $(wildcard tests/start_click/*.conf) tests/start_input/grab.fsc tests/integration/start_spots.fsc tests/integration/xlib.fsc tests/integration/picture.fsc tests/integration/process.fsc $(SHARED_INPUTS) start-click.mk | build
	$(COMPILE) -I tests $< -o $@

CLICK_BASE := $(foreach mode,plain composite,$(addprefix start-click-$(mode)-,burst release painted held))
CLICK_EXTRA := $(foreach mode,plain composite,$(addprefix start-click-$(mode)-,cancel compose multiple dual remapped double pending bound death))
.PHONY: start-click-extra $(CLICK_EXTRA)
start-click-extra: $(CLICK_EXTRA)

.PHONY: start-click-probe start-click-all $(CLICK_BASE)
start-click-probe: build/start-click
	$(PRIVATE) timeout 10 dbus-run-session -- /build/start-click plain probe
start-click-all: start-click-probe $(CLICK_BASE)
CLICK_CASES := $(CLICK_BASE) $(CLICK_EXTRA)
$(CLICK_CASES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
$(filter start-click-composite-%,$(CLICK_CASES)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(CLICK_CASES): build/start-click build/lopix-shell build/lopix-session build/lopix-wm build/lopix-settings
	mkdir -p build/$@
	$(PRIVATE) timeout 30 dbus-run-session -- /build/start-click $(wordlist 3,4,$(subst -, ,$@))
