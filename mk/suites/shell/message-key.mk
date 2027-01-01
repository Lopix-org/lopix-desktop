include mk/suites/integration/ux-review.mk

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

$(MESSAGE_STAGE)/main.fsc: src/shell/main.fsc mk/suites/shell/message-key.mk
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

$(UX_BIN)/message-key: tests/message_key/run.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) tests/settings_frame_access/reader.fsc $(SHARED_INPUTS) mk/suites/shell/message-key.mk $(LIVE_STAMP) | $(UX_BIN)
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
