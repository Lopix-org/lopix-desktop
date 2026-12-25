include Makefile

LIVE_WIDTH ?= 1280
LIVE_HEIGHT ?= 720
LIVE_SCALE ?= 100
LIVE_LIGHT ?= 0

LIVE_STAGE := build/live-stage
LIVE_CAPTURES := build/live-captures
LIVE_STAMP := build/live-stage/.flags

.PHONY: live-session-check live-session-test live-session-scale-test live-session-stale-test live-idle-test live-logout-test live-show-desktop-test live-power-test live-lock-test live-effects-test FORCE

# Mirror notifications.mk and power-daemon.mk (not included here, to
# avoid duplicate Makefile includes). Keep $(LIB_INPUTS) explicit on
# every staged target below.
NOTIFICATION_INPUTS = $(wildcard src/notifications/*.fsc) $(SHARED_INPUTS) notifications.mk
POWER_DAEMON_INPUTS = src/session/power_daemon.fsc src/session/power_coordinator.fsc src/session/idle_source.fsc src/session/power_idle.fsc src/session/idle_settings.fsc src/session/idle_sleep.fsc src/session/sleep_hold.fsc src/session/idle_preferences.fsc src/session/notice.fsc src/session/lock_ctl.fsc src/session/lock_coordinator.fsc src/shared/idle_preferences.fsc src/shared/power_inhibitors.fsc src/shared/brightness.fsc src/shared/backlight.fsc src/session/autostart.fsc src/session/children.fsc power-daemon.mk $(SHARED_INPUTS)

# Rebuild staged binaries when FLAGS, the compiler, or the composite
# changes. FORCE makes the recipe run every time; cmp keeps the
# timestamp when nothing changed, so dependents rebuild exactly when
# the build inputs change.
$(LIVE_STAMP): FORCE | $(LIVE_STAGE)
	@printf '%s\n%s\n%s\n' "$(FLAGS)" "$(FICSHC)" "$$(sha256sum "$(abspath $(COMPOSITE))" | cut -d' ' -f1)" > $@.tmp
	@if [ -f $@ ] && cmp -s $@.tmp $@; then rm -f $@.tmp; else mv $@.tmp $@; fi

live-session-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/live/logind.fsc
	$(COMPILE) -I tests --check tests/live/harness.fsc
	$(COMPILE) -I tests --check tests/live/run.fsc
	$(COMPILE) -I tests --check tests/live/idle.fsc
	$(COMPILE) -I tests --check tests/live/logout.fsc
	$(COMPILE) -I tests --check tests/live/show_desktop.fsc
	$(COMPILE) -I tests --check tests/live/power.fsc

$(LIVE_STAGE) $(LIVE_CAPTURES):
	mkdir -p $@

$(LIVE_STAGE)/lopix-wm: src/main.fsc $(WM) $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-session: src/session/main.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-shell: src/shell/main.fsc $(SHELL_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(SHELL_COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-settings: $(SETTINGS_ENTRY) $(SETTINGS_INPUTS) $(SETTINGS_STAMP) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-notifications: src/notifications/main.fsc $(NOTIFICATION_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-powerd: src/session/power_daemon.fsc $(POWER_DAEMON_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-composite: $(COMPOSITE) $(LIVE_STAMP) $(LIB_INPUTS) | $(LIVE_STAGE)
	cp "$(abspath $(COMPOSITE))" $@
	test "$$(sha256sum "$(abspath $(COMPOSITE))" | cut -d' ' -f1)" = "$$(sha256sum $@ | cut -d' ' -f1)"

build/live-logind: tests/live/logind.fsc tests/backlight/login.fsc live-session.mk $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/live-run: tests/live/run.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc) live-session.mk $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/live-idle: tests/live/idle.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc) live-session.mk $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/live-logout: tests/live/logout.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc) live-session.mk $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/live-show-desktop: tests/live/show_desktop.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc) live-session.mk $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

live-session-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/build/live-captures" /captures --setenv LIVE_WIDTH $(LIVE_WIDTH) --setenv LIVE_HEIGHT $(LIVE_HEIGHT) --setenv LIVE_SCALE $(LIVE_SCALE) --setenv LIVE_LIGHT $(LIVE_LIGHT)
live-session-test: live-session-check $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-settings $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-logind build/live-run
	mkdir -p $(LIVE_CAPTURES)
	$(PRIVATE) timeout 90 dbus-run-session -- /build/live-run

live-session-scale-test: LIVE_SCALE = 200
live-session-scale-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/build/live-captures" /captures --setenv LIVE_WIDTH $(LIVE_WIDTH) --setenv LIVE_HEIGHT $(LIVE_HEIGHT) --setenv LIVE_SCALE $(LIVE_SCALE) --setenv LIVE_LIGHT $(LIVE_LIGHT) --setenv LIVE_SCALE_CHECK 1
live-session-scale-test: live-session-check $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-settings $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-logind build/live-run
	mkdir -p $(LIVE_CAPTURES)
	$(PRIVATE) timeout 90 dbus-run-session -- /build/live-run

# Wakeups and answer times of the idle desktop.
live-idle-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin
live-idle-test: live-session-check $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-logind build/live-idle
	$(PRIVATE) timeout 90 dbus-run-session -- /build/live-idle

# Logging out while Shell waits for an answer from Session.
live-logout-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin
live-logout-test: live-session-check $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-logind build/live-logout
	$(PRIVATE) timeout 90 dbus-run-session -- /build/live-logout

# The lock screen while the locker, its keeper and the Shell die.
$(LIVE_STAGE)-lock/lopix-locker: src/session/locker.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS)
	mkdir -p $(dir $@)
	$(COMPILE) $< -o $@
build/lock-check: tests/lock_screen/check.fsc $(LIVE_STAMP) | build
	$(COMPILE) $< -o $@
build/live-lock: tests/live/lock.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc tests/lock_screen/*.fsc) live-session.mk $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
LIVE_LOCK_PARTS = orders-a orders-b owners missing effects above above-plain
.PHONY: $(addprefix live-lock-,$(LIVE_LOCK_PARTS))
live-lock-test: $(addprefix live-lock-,$(LIVE_LOCK_PARTS))
# The programs are copied, because one part takes the locker away.
$(addprefix live-lock-,$(LIVE_LOCK_PARTS)): PRIVATE_EXTRA = --uid 1000 --gid 1000 --tmpfs /opt/lopix/bin \
	--bind "$(CURDIR)/build/live-captures" /captures \
	--ro-bind tests/live/lock-etc/pam.d /etc/pam.d --ro-bind tests/lock_screen/etc/passwd /etc/passwd
$(addprefix live-lock-,$(LIVE_LOCK_PARTS)): live-lock-%: $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite $(LIVE_STAGE)-lock/lopix-locker build/lock-check build/live-logind build/live-lock
	mkdir -p $(LIVE_CAPTURES)
	$(PRIVATE) timeout 150 dbus-run-session -- sh -c 'cp /build/live-stage/lopix-* /build/live-stage-lock/lopix-locker /opt/lopix/bin && DBUS_SYSTEM_BUS_ADDRESS=$$DBUS_SESSION_BUS_ADDRESS exec /build/live-lock $*'

# The saved effects with the real compositor. Pictures go to build/live-captures.
build/live-effects: tests/live/effects.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc) live-session.mk $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
live-effects-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin --bind "$(CURDIR)/build/live-captures" /captures
live-effects-test: live-session-check $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-effects
	mkdir -p $(LIVE_CAPTURES)
	$(PRIVATE) timeout 150 dbus-run-session -- /build/live-effects

# A new window manager and a new session during Show desktop.
live-show-desktop-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/live-stage" /opt/lopix/bin
live-show-desktop-test: live-session-check $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-show-desktop
	$(PRIVATE) timeout 90 dbus-run-session -- /build/live-show-desktop

# Saved idle times, the lock screen and logind. The password is "right".
$(LIVE_STAGE)/power/.ready: $(LIVE_STAGE)/lopix-wm $(LIVE_STAGE)/lopix-session $(LIVE_STAGE)/lopix-shell $(LIVE_STAGE)/lopix-notifications $(LIVE_STAGE)/lopix-powerd $(LIVE_STAGE)/lopix-composite build/live-locker
	mkdir -p $(@D)
	cp $(filter $(LIVE_STAGE)/%,$^) $(@D)/
	cp build/live-locker $(@D)/lopix-locker
	touch $@

build/live-locker: src/session/locker.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | build
	$(COMPILE) $< -o $@

build/live-lock-check: tests/lock_screen/check.fsc $(LIVE_STAMP) $(LIB_INPUTS) | build
	$(COMPILE) $< -o $@

build/live-power-logind: tests/power_inhibitors/fixture.fsc $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/live-power: tests/live/power.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc) live-session.mk $(SHARED_INPUTS) $(LIVE_STAMP) $(LIB_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

live-power-test: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/$(LIVE_STAGE)/power" /opt/lopix/bin --bind "$(CURDIR)/$(LIVE_CAPTURES)" /captures \
	--ro-bind tests/power_inhibitors/bus.conf /tmp/power-bus.conf --ro-bind build/live-lock-check /tmp/lock-check \
	--ro-bind tests/live/etc/pam.d /etc/pam.d --ro-bind tests/lock_screen/etc/passwd /etc/passwd
live-power-test: live-session-check $(LIVE_STAGE)/power/.ready build/live-lock-check build/live-power-logind build/live-power | $(LIVE_CAPTURES)
	$(PRIVATE) timeout 110 dbus-run-session -- /build/live-power

# Prove stale rebuilds, with a stage of its own and a stand-in for the
# compiler that only writes down its arguments: this is about the rules, not
# about the programs. Another FLAGS must rebuild lopix-shell, the same FLAGS
# must rebuild nothing, and a changed imported (non-main) source or VERSION (-W) of each
# staged program must rebuild it. Also require every *_INPUTS used here to
# expand non-empty.
STALE_STAGE := build/stale-stage
STALE_PROGRAMS := $(addprefix $(STALE_STAGE)/lopix-,wm session shell settings notifications powerd composite)
STALE_MAKE = $(MAKE) -f live-session.mk LIVE_STAGE=$(STALE_STAGE) LIVE_STAMP=$(STALE_STAGE)/.flags FICSHC="bash $(CURDIR)/tests/live/fake-ficshc"
STALE_CHANGES := wm:src/wm/policy.fsc session:src/session/service.fsc shell:src/shell/art.fsc \
	settings:src/settings/host.fsc settings:VERSION notifications:src/notifications/wire.fsc powerd:src/session/power_coordinator.fsc
live-session-stale-test: $(LIB_INPUTS)
	@$(foreach v,WM SHARED_INPUTS SHELL_INPUTS SETTINGS_INPUTS NOTIFICATION_INPUTS POWER_DAEMON_INPUTS LIB_INPUTS,$(if $(strip $($(v))),,echo "stale-test: $(v) expands empty"; exit 1;)) :
	@$(STALE_MAKE) $(STALE_PROGRAMS) FLAGS="-O2 --memory=fast" >$(STALE_STAGE).log
	@cp $(STALE_STAGE)/lopix-shell $(STALE_STAGE).fast
	@$(STALE_MAKE) $(STALE_PROGRAMS) FLAGS="-O2 --memory=strict" >$(STALE_STAGE).log
	@! cmp -s $(STALE_STAGE).fast $(STALE_STAGE)/lopix-shell || { echo "stale-test: FLAGS switch did not rebuild lopix-shell"; exit 1; }
	@$(STALE_MAKE) $(STALE_PROGRAMS) FLAGS="-O2 --memory=strict" >$(STALE_STAGE).log
	@! grep -E "ficshc|cp .*lopix-composite" $(STALE_STAGE).log || { echo "stale-test: same FLAGS recompiled"; exit 1; }
	@for spec in $(STALE_CHANGES); do t=$(STALE_STAGE)/lopix-$${spec%%:*}; f=$${spec#*:}; \
		$(STALE_MAKE) -W $$f $$t FLAGS="-O2 --memory=strict" >$(STALE_STAGE).log || exit 1; \
		grep -q ficshc $(STALE_STAGE).log || { echo "stale-test: $$t not rebuilt after $$f change"; exit 1; }; done
	@echo "live-session-stale-test passed"
