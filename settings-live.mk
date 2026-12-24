include Makefile
# The pages of Settings that show a service, each on its stand-in.
LIVE_PAGES := sound
.PHONY: settings-live $(LIVE_PAGES:%=settings-live-%)
settings-live: $(LIVE_PAGES:%=settings-live-%)
build/settings-live-%: tests/settings_live/%.fsc tests/settings_live/stage.fsc $(wildcard tests/displays/page.fsc tests/integration/*.fsc tests/response/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc) $(SHARED_INPUTS) settings-live.mk | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@
build/live-audio: tests/audio/fixture.fsc settings-live.mk $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
$(LIVE_PAGES:%=settings-live-%): PRIVATE_EXTRA = --bind "$(CURDIR)/build/gallery-live-$*" /gallery \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv GSETTINGS_BACKEND memory
$(LIVE_PAGES:%=settings-live-%): settings-live-%: build/settings-live-% build/lopix-settings build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/gallery-live-$*
	@$(PRIVATE) timeout 90 dbus-run-session -- /build/settings-live-$*
settings-live-sound: build/live-audio
settings-live-sound: private PRIVATE_EXTRA += $(foreach tool,pw-dump wpctl pw-cat,--ro-bind "$(CURDIR)/build/live-audio" /usr/bin/$(tool))
