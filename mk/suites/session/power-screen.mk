include mk/suites/integration/ux-review.mk

# The power screen in the real desktop, with real keys and clicks and a screen reader.
# The login service is a stand-in, so nothing is shut down.
PS_LIVE = power-screen-keys power-screen-mouse power-screen-question power-screen-two
.PHONY: power-screen-test power-screen-blur $(PS_LIVE)
power-screen-test: power-screen-blur $(PS_LIVE)

$(UX_BIN)/power-screen-run: tests/power_screen/run.fsc tests/power_screen/desk.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/session/power-screen.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

power-screen-blur: $(UX_BIN)/power-screen-run
	$< blur

$(PS_LIVE): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_SCALE $(if $(filter power-screen-mouse,$@),200,100)
$(PS_LIVE): $(UX_DESKTOP) $(UX_BIN)/power-screen-run
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,power-screen-run $(patsubst power-screen-%,%,$@)) > build/$@/log 2>&1 || { tail -n 30 build/$@/log; exit 1; }
	@tail -n 1 build/$@/log
