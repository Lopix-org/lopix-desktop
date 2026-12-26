include desktop-keys.mk

# The sound, media, brightness, lock, Print and command keys as real keys in
# the real desktop, with stand-in services, without them, and locked.
MEDIA_STAGE := build/media-keys-stage
MEDIA_CASES := $(addprefix media-keys-,services missing locked print commands settings monitors)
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
$(UX_BIN)/media-keys: tests/media_keys/run.fsc $(wildcard tests/ddc/*.fsc) tests/ux/stage.fsc tests/ux/hardware.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) $(SETTINGS_INPUTS) media-keys.mk $(LIVE_STAMP) | $(UX_BIN)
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

# These two get stand-in monitors on a cable in the place of the kernel's devices.
MEDIA_CABLE := --overlay src/shared/ddc_line.fsc tests/ddc/line.fsc
$(MEDIA_STAGE)-cable/lopix-keys: $(KEYS_PROGRAM) $(wildcard tests/ddc/*.fsc) $(SHARED_INPUTS) $(LIVE_STAMP)
	mkdir -p $(@D)
	$(COMPILE) -I tests $(MEDIA_CABLE) src/keys/main.fsc -o $@
$(MEDIA_STAGE)-cable/lopix-shell: src/shell/main.fsc $(wildcard tests/ddc/*.fsc) $(SHELL_INPUTS) $(LIVE_STAMP)
	mkdir -p $(@D)
	$(SHELL_COMPILE) -I tests $(MEDIA_CABLE) $< -o $@
media-keys-monitors: $(MEDIA_STAGE)-cable/lopix-keys $(MEDIA_STAGE)-cable/lopix-shell
media-keys-monitors: MEDIA_MORE = --ro-bind "$(CURDIR)/$(MEDIA_STAGE)-cable/lopix-keys" /opt/lopix/bin/lopix-keys --ro-bind "$(CURDIR)/$(MEDIA_STAGE)-cable/lopix-shell" /opt/lopix/bin/lopix-shell

$(MEDIA_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(MEDIA_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/pw-dump --ro-bind "$(CURDIR)/$(UX_BIN)/fake-audio" /usr/bin/wpctl $(MEDIA_LOCK) $(MEDIA_MORE)
$(MEDIA_CASES): $(MEDIA_STAGE)/.ready $(UX_BIN)/media-keys $(UX_BIN)/fake-player
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 120 dbus-run-session -- $(call UX_RUN,media-keys $(patsubst media-keys-%,%,$@))
