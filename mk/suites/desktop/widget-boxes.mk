include mk/suites/integration/ux-review.mk

# The widgets that open a box, in the real desktop. SCALE=200 and THEME=silver
# work too.
WIDGET_BOXES_CASES := widget-boxes-playing widget-boxes-load widget-boxes-weather widget-boxes-timer widget-boxes-battery widget-boxes-photo widget-boxes-own widget-boxes-notes widget-boxes-methods widget-boxes-folder widget-boxes-trash
.PHONY: widget-boxes-test $(WIDGET_BOXES_CASES)
widget-boxes-test: $(WIDGET_BOXES_CASES)

$(UX_BIN)/widget-boxes-test: tests/widget_boxes/run.fsc tests/widget_boxes/folders.fsc tests/desktop_icons/home.fsc src/shared/icon_places.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/ux/own_files.fsc tests/ux/weather_items.fsc tests/ux/note_files.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/widget-boxes.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

# The pretended IBus of the kit, on a bus of its own.
$(UX_BIN)/fake-ibus: mk/suites/desktop/widget-boxes.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	git -C "$(LOPIX_LIBS_REPO)" show $(LOPIX_LIBS_REV):tests/methods/ibus.fsc > $@.fsc
	$(COMPILE) $@.fsc -o $@

$(WIDGET_BOXES_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin \
	--ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out \
	--ro-bind "$(CURDIR)/themes/index" /pictures --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE) $(UX_WEATHER)
$(WIDGET_BOXES_CASES): $(UX_DESKTOP) $(UX_BIN)/widget-boxes-test $(UX_BIN)/sound-player $(UX_BIN)/fake-ibus $(UX_BIN)/portal-fixture
	mkdir -p build/$@
	rm -f build/$@/*.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,widget-boxes-test $(patsubst widget-boxes-%,%,$@))
