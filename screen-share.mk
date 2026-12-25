include ux-review.mk

SIGN_RUNS := use ends reader
SIGN_TESTS := $(addprefix screen-share-sign-,$(SIGN_RUNS))
.PHONY: screen-share-check screen-share-capture-test screen-share-question-test screen-share-window-test screen-share-test $(SIGN_TESTS) $(WINDOW_TESTS) $(ASK_TESTS)

build/screen-share-test: tests/screen_share/run.fsc src/session/screen_share.fsc $(wildcard tests/integration/*.fsc) screen-share.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

build/screen-share-question-test: tests/screen_share/question.fsc tests/reader/reader.fsc $(wildcard tests/integration/*.fsc) screen-share.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests -I tests/reader $< -o $@

build/screen-share-window-test: tests/screen_share/window.fsc $(wildcard tests/integration/*.fsc) screen-share.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

# The picture of one window: without a manager, without a compositor and with one.
WINDOW_TESTS := $(addprefix screen-share-window-,bare plain composite)
screen-share-window-test: $(WINDOW_TESTS)
$(WINDOW_TESTS): private PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(WINDOW_TESTS): screen-share-window-%: build/lopix-screen-share build/screen-share-window-test build/lopix-wm
	$(PRIVATE) timeout 90 dbus-run-session -- /build/screen-share-window-test $*

ASK_TESTS := $(addprefix screen-share-question-,plain large small reader)
screen-share-check: build/lopix-screen-share build/screen-share-test build/screen-share-question-test
screen-share-capture-test: screen-share-check
	$(PRIVATE) timeout 60 dbus-run-session -- /build/screen-share-test
screen-share-question-test: $(ASK_TESTS)
$(ASK_TESTS): screen-share-question-%: screen-share-check build/lopix-wm
	$(PRIVATE) timeout 60 dbus-run-session -- /build/screen-share-question-test $*

# What sharing costs. SIZE="3840 2160" for a larger screen. For people, not for the daily run.
SIZE ?= 1920 1080
.PHONY: screen-share-cost
build/screen-share-measure: tests/screen_share/measure.fsc tests/screen_share/receiver.fsc $(wildcard src/record/*.fsc src/session/screen_share*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
screen-share-cost: build/screen-share-measure build/lopix-screen-share
	$(PRIVATE) timeout 110 /build/screen-share-measure $(SIZE)

# The sign on the taskbar, in the real desktop.
$(UX_BIN)/screen-share-sign: tests/screen_share_sign/run.fsc tests/ux/stage.fsc tests/live/harness.fsc $(wildcard tests/integration/*.fsc) tests/settings_frame_access/reader.fsc $(SHARED_INPUTS) screen-share.mk $(LIVE_STAMP) | $(UX_BIN)
	$(COMPILE) -I tests $< -o $@
$(SIGN_TESTS): private PRIVATE_EXTRA = --bind "$(CURDIR)/$(LIVE_STAGE)" /opt/lopix/bin --ro-bind "$(CURDIR)/$(UX_BIN)" /opt/ux --bind "$(CURDIR)/build/$@" /out --setenv UX_THEME $(THEME) --setenv UX_SCALE $(SCALE)
$(SIGN_TESTS): $(UX_DESKTOP) $(UX_BIN)/screen-share-sign
	mkdir -p build/$@
	rm -f build/$@/failed.png
	$(PRIVATE) timeout 150 dbus-run-session -- $(call UX_RUN,screen-share-sign $(patsubst screen-share-sign-%,%,$@))

screen-share-test: screen-share-capture-test screen-share-question-test screen-share-window-test $(SIGN_TESTS)
