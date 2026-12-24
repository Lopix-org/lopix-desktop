# Add timestamps around unique anchors in a private source overlay.
# Do not write to src, the timing fixture, or the pinned library archive.
define newline


endef
before = $(subst $(1),$(2)$(newline)    $(1),$(3))
after = $(subst $(1),$(1)$(newline)    $(2),$(3))
overlay = import first_stamps as stamp$(newline)$(file <src/settings/$(1).fsc)
stock_key = kb.observe(&keys,&event)
stock_layout = if e.reflow {
stock_draw = paint_editor(&canvas,e,&t,&l)
stock_flush = if !present(&d,&canvas) { return 1 }
stock_a = $(call before,$(stock_key),if event.kind == 2 { stamp.receive_first() },$(call overlay,main))
stock_b = $(call before,$(stock_layout),stamp.mark(5),$(stock_a))
stock_c = $(call before,$(stock_draw),stamp.mark(6),$(stock_b))
stock_d = $(call before,$(stock_flush),stamp.mark(9),$(stock_c))
stock_main = $(call after,$(stock_flush),stamp.flush_first(&d),$(stock_d))
stock_rank = e.results = finder.ranked(index_fields[..],needle)
stock_editor = $(call after,$(stock_rank),stamp.mark(3),$(call before,$(stock_rank),stamp.rank_first(e.length == 1),$(call overlay,editor)))

host_key = let ok = event(&e)
host_draw = let c = win.begin_paint(&h.s)
host_body = sheets.paint(c)
host_flush = return win.end_paint(&h.s) && pane.paint(&h.a)
host_done = stamp.mark(9); let submitted = win.end_paint(&h.s); stamp.flush_first(&h.d); return submitted && pane.paint(&h.a)
native_events = $(call before,$(host_key),if e.kind == 2 { stamp.receive_first() },$(call overlay,host_events))
host_b = $(call before,$(host_draw),stamp.mark(6),$(call overlay,host_publish))
host_c = $(call before,$(host_body),stamp.mark(8),$(host_b))
native_publish = $(subst $(host_flush),$(host_done),$(host_c))
pane_start = p.area = place_box(v,area)
pane_rank = let hits = rank.ranked(m.index,needle)
pane_tree = let tree = Box { x:area.x,y:area.y+top.h,w:area.w,h:area.h-top.h-bottom.h }
pane_end = for node in p.tree.nodes { if input_index
pane_done = if f.short_title == null { paint_commands
pane_a = $(call before,$(pane_start),stamp.mark(1),$(call overlay,frame))
pane_b = $(call before,$(pane_rank),stamp.rank_first(p.filter_state.bytes[1] == 0),$(pane_a))
pane_c = $(call after,$(pane_rank),stamp.mark(3),$(pane_b))
pane_d = $(call before,$(pane_tree),stamp.mark(4),$(pane_c))
pane_e = $(call before,$(pane_end),stamp.mark(5),$(pane_d))
native_frame = $(call before,$(pane_done),stamp.mark(7),$(pane_e))

PROBE_DIR := build/first-src
$(PROBE_DIR)/settings: | build
	mkdir -p $@
$(PROBE_DIR)/.ready: tests/settings_firstresult/probes.mk tests/settings_firstresult/stamps.fsc $(wildcard src/settings/*.fsc) | $(PROBE_DIR)/settings
	$(file >$(PROBE_DIR)/settings/main.fsc,$(stock_main))
	$(file >$(PROBE_DIR)/settings/editor.fsc,$(stock_editor))
	$(file >$(PROBE_DIR)/settings/frame.fsc,$(native_frame))
	$(file >$(PROBE_DIR)/settings/host_events.fsc,$(native_events))
	$(file >$(PROBE_DIR)/settings/host_publish.fsc,$(native_publish))
	$(file >$(PROBE_DIR)/settings/host_input.fsc,$(native_input))
	cp tests/settings_firstresult/stamps.fsc $(PROBE_DIR)/first_stamps.fsc
	cp src/settings/candidate.fsc $(PROBE_DIR)/settings/
	touch $@

build/probe-stock: private ENTRY = main
build/probe-native: private ENTRY = candidate
build/probe-stock build/probe-native: $(PROBE_DIR)/.ready $(SHARED_INPUTS)
	$(FICSHC) -I $(PROBE_DIR) $(filter-out $(FICSHC),$(COMPILE)) $(PROBE_DIR)/settings/$(ENTRY).fsc -o $@

# Quiet control moves readback beyond the first paint. Never pool its
# intentionally delayed observer times with the matched distributions.
probe_cases := probe-stock-graphite-plain probe-native-graphite-plain quiet-native-graphite-plain quiet-stock-graphite-plain
.PHONY: first-probes $(probe_cases)
.NOTPARALLEL: first-probes
first-probes: $(probe_cases)
$(probe_cases): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(probe_cases): build/probe-stock build/probe-native build/first-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/first-observer $(subst -, ,$@)

# Confirm actual semantic hit, enabled state and prior source at dispatch.
# This is after the observer sent the unpaced motion and Button1 request.
host_hit = let hit = sheets.hit(x,y)
define check_leaf
if e.kind == 4 && e.detail == 1 && x == 787 && y == 218 {
        let target = sheets.describe(hit)
        if !free || sheets.kind != sheets.Kind.Styles || sheets.components.layer != Surface.Panel ||
            !sheets.components.follow.items[0].model.checked || sheets.components.desktop_accent != 0 ||
            !target.state.visible || !target.state.enabled || target.name == null || !str_equal(target.name,"Leaf") {
            io_eprintln("invalid Leaf press"); os_exit(1)
        }
        io_eprintln("enabled Leaf press from Follow Amber")
    }
endef
native_input = import std.io$(newline)import std.os$(newline)import std.mem$(newline)import shared.theme$(newline)$(call after,$(host_hit),$(check_leaf),$(call overlay,host_input))
