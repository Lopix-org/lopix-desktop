include Makefile

LIVE_WIDTH ?= 1280
LIVE_HEIGHT ?= 720
LIVE_SCALE ?= 100
LIVE_LIGHT ?= 0

LIVE_STAGE := build/live-stage
LIVE_CAPTURES := build/live-captures

.PHONY: live-session-check live-session-test

live-session-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/live/logind.fsc
	$(COMPILE) -I tests --check tests/live/harness.fsc
	$(COMPILE) -I tests --check tests/live/run.fsc

$(LIVE_STAGE) $(LIVE_CAPTURES):
	mkdir -p $@

$(LIVE_STAGE)/lopix-wm: src/main.fsc $(WM) $(SHARED_INPUTS) | $(LIVE_STAGE)
	if [ -f $@ ] && [ $@ -nt $< ]; then touch $@; else $(COMPILE) $< -o $@; fi

$(LIVE_STAGE)/lopix-session: src/session/main.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) | $(LIVE_STAGE)
	if [ -f $@ ] && [ $@ -nt $< ]; then touch $@; else $(COMPILE) $< -o $@; fi

$(LIVE_STAGE)/lopix-shell: src/shell/main.fsc $(SHELL_INPUTS) | $(LIVE_STAGE)
	if [ -f $@ ] && [ $@ -nt $< ]; then touch $@; elif [ -f build/lopix-shell ] && [ build/lopix-shell -nt $< ]; then cp build/lopix-shell $@; else $(SHELL_COMPILE) $< -o $@; fi

$(LIVE_STAGE)/lopix-settings: $(SETTINGS_ENTRY) $(SETTINGS_INPUTS) $(SETTINGS_STAMP) | $(LIVE_STAGE)
	if [ -f $@ ] && [ $@ -nt $< ]; then touch $@; elif [ -f build/lopix-settings ] && [ build/lopix-settings -nt $< ]; then cp build/lopix-settings $@; else $(COMPILE) $< -o $@; fi

$(LIVE_STAGE)/lopix-notifications: src/notifications/main.fsc $(NOTIFICATION_INPUTS) | $(LIVE_STAGE)
	if [ -f $@ ] && [ $@ -nt $< ]; then touch $@; else $(COMPILE) $< -o $@; fi

$(LIVE_STAGE)/lopix-powerd: src/session/power_daemon.fsc $(POWER_DAEMON_INPUTS) | $(LIVE_STAGE)
	if [ -f $@ ] && [ $@ -nt $< ]; then touch $@; else $(COMPILE) $< -o $@; fi

$(LIVE_STAGE)/lopix-composite: | $(LIVE_STAGE)
	cp "$(abspath $(COMPOSITE))" $@
	test "$$(sha256sum "$(abspath $(COMPOSITE))" | cut -d' ' -f1)" = "$$(sha256sum $@ | cut -d' ' -f1)"

build/live-logind: tests/live/logind.fsc live-session.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/live-run: tests/live/run.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc) live-session.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

live-session-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/build/live-captures" /captures --setenv LIVE_WIDTH $(LIVE_WIDTH) --setenv LIVE_HEIGHT $(LIVE_HEIGHT) --setenv LIVE_SCALE $(LIVE_SCALE) --setenv LIVE_LIGHT $(LIVE_LIGHT)
live-session-test: live-session-check $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-settings $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-logind build/live-run
	mkdir -p $(LIVE_CAPTURES)
	$(PRIVATE) timeout 90 dbus-run-session -- /build/live-run
