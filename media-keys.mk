include desktop-keys.mk

# The sound, media, brightness, lock, Print and command keys as real keys in
# the real desktop, with stand-in services, without them, and locked.
MEDIA_STAGE := build/media-keys-stage
MEDIA_CASES := $(addprefix media-keys-,services missing locked print commands settings)
KEYS_PROGRAM := $(wildcard src/keys/*.fsc) src/settings/placement.fsc src/shared/lock_mark.fsc
.PHONY: media-keys-check media-keys-test $(MEDIA_CASES)
media-keys-test: media-keys-check $(MEDIA_CASES)
media-keys-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/media_keys/run.fsc

build/lopix-keys: $(KEYS_PROGRAM) media-keys.mk $(SHARED_INPUTS) | build
	$(COMPILE) src/keys/main.fsc -o $@

$(MEDIA_STAGE)/lopix-keys: $(KEYS_PROGRAM) $(SHARED_INPUTS) $(LIVE_STAMP)
	mkdir -p $(MEDIA_STAGE)
	$(COMPILE) src/keys/main.fsc -o $@
$(MEDIA_STAGE)/lopix-screenshot: src/shell/screenshot_tool.fsc $(SHARED_INPUTS) $(LIVE_STAMP)
	mkdir -p $(MEDIA_STAGE)
	$(COMPILE) $< -o $@
$(MEDIA_STAGE)/lopix-screenshot-overlay: src/shell/screenshot_overlay.fsc $(SHARED_INPUTS) $(LIVE_STAMP)
	mkdir -p $(MEDIA_STAGE)
	$(COMPILE) $< -o $@
$(MEDIA_STAGE)/lopix-recorder: src/record/main.fsc $(wildcard src/record/*.fsc) $(SHARED_INPUTS) $(LIVE_STAMP)
	mkdir -p $(MEDIA_STAGE)
	$(COMPILE) $< -o $@
$(MEDIA_STAGE)/.ready: $(KEYS_STAGE)/.ready $(addprefix $(MEDIA_STAGE)/,lopix-keys lopix-recorder lopix-screenshot lopix-screenshot-overlay)
	cp $(KEYS_STAGE)/lopix-* $(MEDIA_STAGE)/
	touch $@

$(UX_BIN)/fake-player: tests/mpris/player.fsc media-keys.mk $(LIB_INPUTS) $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@
$(UX_BIN)/media-keys: tests/media_keys/run.fsc tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SETTINGS_INPUTS) media-keys.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@

# The lock screen asks this instead of the real password check.
$(MEDIA_STAGE)-pam/.ready: tests/lock_screen/etc/pam.d/lopix-test media-keys.mk
	mkdir -p $(@D)
	sed 's|/build/lock-check|/opt/ux/lock-check|' $< >$(@D)/login
	touch $@
$(UX_BIN)/lock-check: tests/lock_screen/check.fsc $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) $< -o $@
media-keys-locked: $(MEDIA_STAGE)-pam/.ready $(UX_BIN)/lock-check
media-keys-locked: MEDIA_LOCK = --ro-bind "$(CURDIR)/$(MEDIA_STAGE)-pam" /etc/pam.d --ro-bind tests/lock_screen/etc/passwd /etc/passwd

$(MEDIA_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(MEDIA_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/pw-dump --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/wpctl $(MEDIA_LOCK)
$(MEDIA_CASES): $(MEDIA_STAGE)/.ready $(UX_BIN)/media-keys $(UX_BIN)/fake-player
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 120 dbus-run-session -- $(call UX_RUN,media-keys $(patsubst media-keys-%,%,$@))
