include mk/suites/integration/ux-review.mk

# clipboard-panel
# The clipboard history in the real desktop, with apps of GTK and Qt, a real
# terminal, the real lock screen, real keys and clicks and a screen reader. The
# list without a screen is in quick.mk.
CLIPBOARD_CASES := $(addprefix clipboard-panel-,apps sizes pictures slow emoji secret bad keys many off settings lock terminal gone edges-top edges-left edges-right)
.PHONY: clipboard-panel-check clipboard-panel-test $(CLIPBOARD_CASES)
clipboard-panel-test: clipboard-panel-check $(CLIPBOARD_CASES)
clipboard-panel-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/clipboard_panel.fsc
	$(COMPILE) -I tests --check tests/clipboard_panel/run.fsc

$(UX_BIN)/clipboard-run: tests/clipboard_panel/run.fsc tests/clipboard_panel/desk.fsc tests/clipboard_panel/said.fsc tests/lock_screen/memory.fsc tests/ux/named.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/shell/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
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

# message-key
# The shortcut that moves the keyboard to Undo of a message, as real keys in
# the real desktop. Nothing in the Shell shows a message yet, so this Shell is
# src/shell/main.fsc with one import and one call added. See
# tests/message_key/host.fsc.
MESSAGE_STAGE := build/message-key-stage
MESSAGE_CASES := message-key-keys message-key-end message-key-setting
.PHONY: message-key-check message-key-test message-key-reader $(MESSAGE_CASES)
message-key-test: message-key-check $(MESSAGE_CASES)
message-key-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/message_key/run.fsc

$(MESSAGE_STAGE)/main.fsc: src/shell/main.fsc mk/suites/shell/ux-review-checks.mk
	mkdir -p $(MESSAGE_STAGE)
	sed -e 's/^import shell.menus as menus$$/&\nimport message_key.host as message_host/' \
		-e 's/^    menus.start(&d)$$/&\n    message_host.start(\&surfaces.panel,\&st.room)/' $< > $@
	test "$$(diff $< $@ | grep -c '^>')" = 2 && test "$$(diff $< $@ | grep -c '^<')" = 0

$(MESSAGE_STAGE)/shell: $(MESSAGE_STAGE)/main.fsc tests/message_key/host.fsc $(SHELL_INPUTS) $(LIVE_STAMP)
	$(SHELL_COMPILE) -I tests $< -o $@

$(MESSAGE_STAGE)/bin/.ready: $(UX_DESKTOP) $(MESSAGE_STAGE)/shell
	mkdir -p $(MESSAGE_STAGE)/bin
	cp $(LIVE_STAGE)/lopix-* $(MESSAGE_STAGE)/bin/
	cp $(MESSAGE_STAGE)/shell $(MESSAGE_STAGE)/bin/lopix-shell
	touch $@

$(UX_BIN)/message-key: tests/message_key/run.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) tests/settings_frame_access/reader.fsc $(SHARED_INPUTS) mk/suites/shell/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(MESSAGE_CASES) message-key-reader: private PRIVATE_EXTRA = --bind "$(CURDIR)/$(MESSAGE_STAGE)/bin" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE) $(MESSAGE_READER)
# Needs ORCA_ROOT, an unpacked Orca, as in reader-pointer.mk. "Orca reads the
# message once" needs libraries where Undo is beside the message.
message-key-reader: private MESSAGE_READER = --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages --setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 \
	--setenv GSETTINGS_BACKEND memory --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(MESSAGE_CASES) message-key-reader: $(MESSAGE_STAGE)/bin/.ready $(UX_BIN)/message-key
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,message-key $(patsubst message-key-%,%,$@))

# status-icons
# The status icons, the clock and the show desktop strip in the real desktop.
STATUS_ICONS_CASES := status-icons-mouse status-icons-states status-icons-keys status-icons-edges status-icons-sound status-icons-network status-icons-bluetooth status-icons-power status-icons-menu status-icons-order status-icons-added status-icons-desktop
.PHONY: status-icons-test $(STATUS_ICONS_CASES)
status-icons-test: $(STATUS_ICONS_CASES)

$(UX_BIN)/status-icons-test: tests/status_icons/run.fsc tests/settings_frame_access/reader.fsc tests/ux/stage.fsc tests/ux/named.fsc tests/ux/hardware.fsc tests/ux/sounds.fsc tests/ux/blue.fsc tests/clipboard_panel/desk.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) mk/suites/shell/ux-review-checks.mk $(LIVE_STAMP) | $(UX_BIN)
	$(BUILD_TEST)

$(STATUS_ICONS_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" $(SOUND_LIBRARY) --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(STATUS_ICONS_CASES): $(UX_DESKTOP) $(UX_BIN)/status-icons-test $(UX_BIN)/sound-player
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,status-icons-test $(patsubst status-icons-%,%,$@))
