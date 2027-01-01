include mk/suites/integration/ux-review.mk

# The clipboard history in the real desktop, with apps of GTK and Qt, a real
# terminal, the real lock screen, real keys and clicks and a screen reader. The
# list without a screen is in quick.mk.
CLIPBOARD_CASES := $(addprefix clipboard-panel-,apps sizes pictures slow emoji secret bad keys many off settings lock terminal gone edges-top edges-left edges-right)
.PHONY: clipboard-panel-check clipboard-panel-test $(CLIPBOARD_CASES)
clipboard-panel-test: clipboard-panel-check $(CLIPBOARD_CASES)
clipboard-panel-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/clipboard_panel.fsc
	$(COMPILE) -I tests --check tests/clipboard_panel/run.fsc

$(UX_BIN)/clipboard-run: tests/clipboard_panel/run.fsc tests/clipboard_panel/desk.fsc tests/clipboard_panel/said.fsc tests/lock_screen/memory.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/shell/clipboard-panel.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

# Its programs are copied, so that the lock screen is there for one of them. The
# capability is for looking into the memory of the Shell and the Session. What
# they say goes to a file, and no copy may be in it.
clipboard-panel-many: private CLIPBOARD_SCALE = 200
$(CLIPBOARD_CASES): private PRIVATE_EXTRA = --cap-add CAP_SYS_PTRACE --tmpfs /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --ro-bind "$(CURDIR)/tests" /tests --bind "$(CURDIR)/build/$@" /out --setenv UX_SCALE $(or $(CLIPBOARD_SCALE),100)
$(CLIPBOARD_CASES): $(UX_DESKTOP) $(UX_BIN)/clipboard-run $(UX_BIN)/clipboard-owner $(UX_BIN)/clipboard-picture.py $(LIVE_STAGE)-lock/lopix-locker
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- sh -c 'cp /build/live-stage/lopix-* /build/live-stage-lock/lopix-locker /opt/lopix/bin && DBUS_SYSTEM_BUS_ADDRESS=$$DBUS_SESSION_BUS_ADDRESS exec /opt/ux/clipboard-run $(patsubst clipboard-panel-%,%,$@)' > build/$@/log 2>&1 || { tail -n 30 build/$@/log; exit 1; }
	@! grep -E "planted-7391|ordinary-5522|tail-mark-6630" build/$@/log
	@tail -n 1 build/$@/log
