include mk/suites/integration/ux-review.mk

# The rare cases of Start in the real desktop.
START_ODD_CASES := start-odd-move start-odd-out start-odd-pins start-odd-first start-odd-edges start-odd-options
.PHONY: start-odd-test $(START_ODD_CASES)
start-odd-test: $(START_ODD_CASES)

$(UX_BIN)/start-odd-test: tests/start_odd/run.fsc tests/settings_frame_access/reader.fsc tests/desktop_icons/home.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/start/start-odd.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(START_ODD_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(START_ODD_CASES): $(UX_DESKTOP) $(UX_BIN)/start-odd-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,start-odd-test $(patsubst start-odd-%,%,$@))
