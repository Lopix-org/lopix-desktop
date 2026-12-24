include ux-review.mk

# Every new default pressed as real keys in the real desktop, a saved file
# from before these defaults, and a file that clears all of them.
KEYS_STAGE := build/desktop-keys-stage
KEYS_CASES := desktop-keys-defaults desktop-keys-saved desktop-keys-cleared
.PHONY: desktop-keys-check desktop-keys-test $(KEYS_CASES)
desktop-keys-test: desktop-keys-check $(KEYS_CASES)
desktop-keys-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/desktop_keys/run.fsc

$(KEYS_STAGE)/lopix-locker: src/session/locker.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) $(LIVE_STAMP)
	mkdir -p $(KEYS_STAGE)
	$(COMPILE) $< -o $@

# Its own copy, so that no other live suite starts to find a locker.
$(KEYS_STAGE)/.ready: $(UX_DESKTOP) $(KEYS_STAGE)/lopix-locker
	cp $(LIVE_STAGE)/lopix-* $(KEYS_STAGE)/
	touch $@

$(UX_BIN)/desktop-keys: tests/desktop_keys/run.fsc tests/window_menu/popups.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) desktop-keys.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

$(KEYS_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(KEYS_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out
$(KEYS_CASES): $(KEYS_STAGE)/.ready $(UX_BIN)/desktop-keys
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 90 dbus-run-session -- $(call UX_RUN,desktop-keys $(patsubst desktop-keys-%,%,$@))
