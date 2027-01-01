include mk/suites/desktop/desktop-keys.mk

# Super pressed alone as a real key in the real desktop, everything that must
# not count as alone, programs that hold the keyboard, and the switch.
SUPER_CASES := super-key-alone super-key-others super-key-pointer super-key-defaults super-key-held super-key-setting
.PHONY: super-key-check super-key-test $(SUPER_CASES)
super-key-test: super-key-check $(SUPER_CASES)
super-key-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/super_key/run.fsc

$(UX_BIN)/super-key: tests/super_key/run.fsc tests/window_menu/popups.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/shell/super-key.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(UX_BIN)/lopix-screenshot-overlay: $(OVERLAY_INPUTS) mk/suites/shell/super-key.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) $< -o $@

$(SUPER_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(KEYS_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(SUPER_CASES): $(KEYS_STAGE)/.ready $(UX_BIN)/super-key $(UX_BIN)/lopix-screenshot-overlay
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,super-key $(patsubst super-key-%,%,$@))
