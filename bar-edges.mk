include ux-review.mk

# The taskbar on every edge of the real desktop, moved with its own menu.
# SCALE=200 and THEME=silver work too. PICTURES=1 keeps a picture of every popup.
BAR_EDGES := $(addprefix bar-edges-,first second length)
.PHONY: bar-edges-test $(BAR_EDGES)
bar-edges-test: $(BAR_EDGES)

$(UX_BIN)/bar-edges-test: tests/bar_edges/run.fsc tests/tray_icons/apps.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) bar-edges.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

$(BAR_EDGES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin \
	--ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out \
	--ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/pw-dump --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/wpctl \
	--setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE) $(if $(PICTURES),--setenv PICTURES 1)
$(BAR_EDGES): $(UX_DESKTOP) $(UX_BIN)/bar-edges-test $(UX_BIN)/tray-app
	mkdir -p build/$@
	rm -f build/$@/*.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,bar-edges-test $(patsubst bar-edges-%,%,$@))
