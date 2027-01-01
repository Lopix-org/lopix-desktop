include mk/suites/integration/ux-review.mk

# The Overview in the real desktop, with real keys and clicks and a screen reader.
.PHONY: overview-test overview-layout overview-keys overview-mouse
overview-test: overview-layout overview-keys overview-mouse

$(UX_BIN)/overview-run: tests/overview/run.fsc tests/overview/desk.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/wm/overview.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

overview-layout: $(UX_BIN)/overview-run
	$< layout

overview-keys overview-mouse: private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_SCALE $(if $(filter overview-mouse,$@),200,100)
overview-keys overview-mouse: $(UX_DESKTOP) $(UX_BIN)/overview-run
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,overview-run $(patsubst overview-%,%,$@)) > build/$@/log 2>&1 || { tail -n 30 build/$@/log; exit 1; }
	@tail -n 1 build/$@/log
