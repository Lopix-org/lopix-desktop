include ux-review.mk

# Start in the real desktop: what a user does in it, 200 apps, a long list, every edge
# of the screen and a small screen. SCALE=200 and THEME=silver work too. The
# pictures are in build/start-layout-CASE.
START_LAYOUT_CASES := $(addprefix start-layout-,use find files long edges small)
.PHONY: start-layout-test $(START_LAYOUT_CASES) start-layout-time
start-layout-test: $(START_LAYOUT_CASES)

$(UX_BIN)/start-layout-run: tests/start_layout/run.fsc tests/start_layout/files.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) start-layout.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

$(START_LAYOUT_CASES) start-layout-time: private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE) $(if $(SHELL_BINARY),--ro-bind "$(SHELL_BINARY)" /opt/lopix/bin/lopix-shell)
$(UX_BIN)/desktop-icon-clip: tests/desktop_icon_menus/clip.fsc $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) $< -o $@
$(START_LAYOUT_CASES) start-layout-time: $(UX_DESKTOP) $(UX_BIN)/start-layout-run $(UX_BIN)/desktop-icon-clip
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,start-layout-run $(patsubst start-layout-%,%,$@) $(if $(filter %-time,$@),$(APPS)))
