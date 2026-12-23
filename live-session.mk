include Makefile

LIVE_WIDTH ?= 1280
LIVE_HEIGHT ?= 720
LIVE_SCALE ?= 100
LIVE_LIGHT ?= 0

LIVE_STAGE := build/live-stage
LIVE_CAPTURES := build/live-captures
LIVE_STAMP := build/live-stage/.flags

.PHONY: live-session-check live-session-test live-session-scale-test live-session-stale-test

# Rebuild staged binaries when FLAGS, the compiler, or the composite
# changes. The stamp is only rewritten when its content changes, so
# dependents rebuild exactly when the build inputs change.
$(LIVE_STAMP): | $(LIVE_STAGE)
	@printf '%s\n%s\n%s\n' "$(FLAGS)" "$(FICSHC)" "$$(sha256sum "$(abspath $(COMPOSITE))" | cut -d' ' -f1)" > $@.tmp
	@if [ -f $@ ] && cmp -s $@.tmp $@; then rm -f $@.tmp; else mv $@.tmp $@; fi

live-session-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/live/logind.fsc
	$(COMPILE) -I tests --check tests/live/harness.fsc
	$(COMPILE) -I tests --check tests/live/run.fsc

$(LIVE_STAGE) $(LIVE_CAPTURES):
	mkdir -p $@

$(LIVE_STAGE)/lopix-wm: src/main.fsc $(WM) $(SHARED_INPUTS) $(LIVE_STAMP) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-session: src/session/main.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) $(LIVE_STAMP) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-shell: src/shell/main.fsc $(SHELL_INPUTS) $(LIVE_STAMP) | $(LIVE_STAGE)
	$(SHELL_COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-settings: $(SETTINGS_ENTRY) $(SETTINGS_INPUTS) $(SETTINGS_STAMP) $(LIVE_STAMP) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-notifications: src/notifications/main.fsc $(NOTIFICATION_INPUTS) $(LIVE_STAMP) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-powerd: src/session/power_daemon.fsc $(POWER_DAEMON_INPUTS) $(LIVE_STAMP) | $(LIVE_STAGE)
	$(COMPILE) $< -o $@

$(LIVE_STAGE)/lopix-composite: $(COMPOSITE) $(LIVE_STAMP) | $(LIVE_STAGE)
	cp "$(abspath $(COMPOSITE))" $@
	test "$$(sha256sum "$(abspath $(COMPOSITE))" | cut -d' ' -f1)" = "$$(sha256sum $@ | cut -d' ' -f1)"

build/live-logind: tests/live/logind.fsc live-session.mk $(SHARED_INPUTS) $(LIVE_STAMP) | build
	$(COMPILE) -I tests $< -o $@

build/live-run: tests/live/run.fsc $(wildcard tests/live/*.fsc tests/integration/*.fsc) live-session.mk $(SHARED_INPUTS) $(LIVE_STAMP) | build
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

# Prove a changed imported source rebuilds the staged binary: copy the
# checkout (no build/), build fast, change src/shell/art.fsc, rebuild,
# and require the staged lopix-shell hash to change.
live-session-stale-test:
	@rm -rf /tmp/lopix-stale-test
	@mkdir -p /tmp/lopix-stale-test
	@tar --exclude=build --exclude=.git -cf - . | tar -C /tmp/lopix-stale-test -xf -
	@cd /tmp/lopix-stale-test && FICSH_ROOT="$(FICSH_ROOT)" LOPIX_LIBS_REPO="$(LOPIX_LIBS_REPO)" SERVER="$(SERVER)" COMPOSITE="$(COMPOSITE)" make -f live-session.mk live-session-test >/tmp/lopix-stale-test.log 2>&1 || { echo "stale-test: initial build failed"; tail -n 20 /tmp/lopix-stale-test.log; exit 1; }
	@sha256sum /tmp/lopix-stale-test/build/live-stage/lopix-shell > /tmp/lopix-stale-before.txt
	@sed -i 's/0xff7840/0xff7841/' /tmp/lopix-stale-test/src/shell/art.fsc
	@cd /tmp/lopix-stale-test && FICSH_ROOT="$(FICSH_ROOT)" LOPIX_LIBS_REPO="$(LOPIX_LIBS_REPO)" SERVER="$(SERVER)" COMPOSITE="$(COMPOSITE)" make -f live-session.mk live-session-test >/tmp/lopix-stale-test2.log 2>&1 || { echo "stale-test: rebuild failed"; tail -n 20 /tmp/lopix-stale-test2.log; exit 1; }
	@sha256sum /tmp/lopix-stale-test/build/live-stage/lopix-shell > /tmp/lopix-stale-after.txt
	@if cmp -s /tmp/lopix-stale-before.txt /tmp/lopix-stale-after.txt; then echo "stale-test: staged binary did not rebuild"; exit 1; fi
	@echo "live-session-stale-test passed"
