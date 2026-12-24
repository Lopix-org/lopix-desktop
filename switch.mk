include ux-review.mk

SWITCHER_CASES := switcher-keys switcher-many switcher-plain switcher-reader
.PHONY: switch-test switch-plain switch-composite $(SWITCHER_CASES)
switch-test: switch-plain switch-composite $(SWITCHER_CASES)
switch-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
switch-plain switch-composite: build/switch-test build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 35 dbus-run-session -- /build/switch-test $@

build/switch-test: tests/switch/run.fsc tests/shortcuts/product.fsc switch.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests/shortcuts --check $<
	$(COMPILE) -I tests/shortcuts $< -o $@

# The popup in the real desktop: keys and pointer, 1 to 40 windows with times
# and leaks, no compositor, screen reader. Screenshots go to build/<case>.
$(UX_BIN)/switcher-run: tests/switcher/run.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) tests/settings_frame_access/reader.fsc $(SHARED_INPUTS) switch.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

SWITCHER_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(SWITCHER_CASES): private PRIVATE_EXTRA = $(SWITCHER_EXTRA)
switcher-plain: private PRIVATE_EXTRA = $(SWITCHER_EXTRA) --ro-bind /dev/null /opt/lopix/bin/lopix-composite
$(SWITCHER_CASES): $(UX_DESKTOP) $(UX_BIN)/switcher-run
	mkdir -p build/$@
	rm -f build/$@/*.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,switcher-run $(patsubst switcher-%,%,$@))
