include mk/suites/integration/ux-review.mk

# Files that are dragged between the desktop, its folders and other programs.
# The other side is a real GTK and a real Qt program.
DESKTOP_DRAG_CASES := $(addprefix desktop-drag-,folder place drive readonly full gtk qt large)
.PHONY: desktop-drag-test $(DESKTOP_DRAG_CASES)
desktop-drag-test: $(DESKTOP_DRAG_CASES)

$(UX_BIN)/desktop-drag-test: tests/desktop_drag/run.fsc tests/widget_boxes/folders.fsc tests/desktop_icons/home.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/desktop/desktop-drag.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(DESKTOP_DRAG_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --ro-bind "$(CURDIR)/tests/desktop_drag" /peers
# A folder on a small drive of its own.
desktop-drag-full: private PRIVATE_EXTRA += --size 65536 --tmpfs /tmp/home/Desktop/Projects
desktop-drag-large: private PRIVATE_EXTRA += --setenv UX_SCALE 200 --setenv UX_THEME $(THEME)
$(DESKTOP_DRAG_CASES): $(UX_DESKTOP) $(UX_BIN)/desktop-drag-test
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,desktop-drag-test $(patsubst desktop-drag-%,%,$@))
