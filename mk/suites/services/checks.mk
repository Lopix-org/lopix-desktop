include Makefile

# appearance-portal
.PHONY: appearance-portal-check appearance-portal-test
appearance-portal-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/appearance_portal.fsc
	$(COMPILE) --check tests/appearance_portal/run.fsc

appearance-portal-test: appearance-portal-check build/appearance-portal-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/appearance-portal-test

build/appearance-portal-test: tests/appearance_portal/run.fsc src/shared/appearance_portal.fsc $(SHARED_INPUTS) mk/suites/services/checks.mk | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

# bus-recovery
BUS_RECOVERY_INPUTS = $(wildcard tests/bus_recovery/*.fsc tests/bus_hold/*.fsc src/shell/*.fsc) $(SHARED_INPUTS) mk/suites/services/checks.mk
BUS_RECOVERY_BINS = build/qn-fixture build/battery-mock build/power-profiles-fixture build/bluetooth-fixture build/bus-recovery-test

$(call test-program,bus-recovery-test,bus_recovery/run,$(BUS_RECOVERY_INPUTS))
$(call test-program,history-panel,bus_recovery/panel,$(BUS_RECOVERY_INPUTS))
$(call test-program,history-recovery-test,bus_recovery/history,$(BUS_RECOVERY_INPUTS))

.PHONY: bus-recovery-check bus-recovery-test history-recovery-test foreign-scan-test
bus-recovery-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/reopen.fsc
	$(COMPILE) -I tests --check tests/bus_recovery/run.fsc
	$(COMPILE) -I tests --check tests/bus_recovery/panel.fsc
	$(COMPILE) -I tests --check tests/bus_recovery/history.fsc
bus-recovery-test: bus-recovery-check $(BUS_RECOVERY_BINS)
	$(PRIVATE) timeout 120 /build/bus-recovery-test
history-recovery-test: bus-recovery-check build/history-panel build/history-recovery-test
	$(PRIVATE) timeout 60 /build/history-recovery-test
foreign-scan-test: bus-recovery-check $(BUS_RECOVERY_BINS)
	$(PRIVATE) timeout 60 /build/bus-recovery-test scan

# handler-session
.PHONY: handler-session-test
build/handler-session-test: tests/handler_session/run.fsc $(SHARED_INPUTS) mk/suites/services/checks.mk | build
	$(COMPILE) $< -o $@
handler-session-test: PRIVATE_EXTRA = --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
handler-session-test: build/lopix-session build/handler-session-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/handler-session-test

# handlers
.PHONY: handlers-test
build/handlers-test: tests/handlers/run.fsc $(wildcard tests/handlers/*.fsc src/session/handlers*.fsc) $(SHARED_INPUTS) mk/suites/services/checks.mk | build
	$(COMPILE) $< -o $@
handlers-test: PRIVATE_EXTRA = --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local
handlers-test: build/handlers-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/handlers-test

# mpris
.PHONY: mpris-check mpris-test
mpris-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/mpris/player.fsc
	$(COMPILE) -I tests --check tests/mpris/players.fsc

$(call test-program,mpris-player,mpris/player,mk/suites/services/checks.mk)
$(call test-program,mpris-players,mpris/players,src/keys/player.fsc src/keys/words.fsc mk/suites/services/checks.mk)

mpris-test: mpris-check build/mpris-player build/mpris-players
	$(PRIVATE) timeout 60 dbus-run-session -- /build/mpris-players

# network-ops
.PHONY: network-ops-check network-ops-test
network-ops-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/network_ops.fsc
	$(COMPILE) -I tests --check tests/network_ops/fixture.fsc
	$(COMPILE) -I tests --check tests/network_ops/run.fsc

build/network-ops-bus.conf: tests/network_ops/bus.conf | build
	cp $< $@
$(call test-program,network-ops-fixture,network_ops/fixture,mk/suites/services/checks.mk)
$(call test-program,network-ops-test,network_ops/run,tests/integration/private_bus.fsc mk/suites/services/checks.mk)

network-ops-test: network-ops-check build/network-ops-bus.conf build/network-ops-fixture build/network-ops-test
	$(PRIVATE) timeout 90 /build/network-ops-test

# portal-integration
.PHONY: portal-integration-check portal-integration-test
portal-integration-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/portal_integration/probe.fsc

build/app-portal-probe: tests/portal_integration/probe.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

portal-integration-test: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/portal_integration" /portal-tests --ro-bind "$(CURDIR)/session/lopix-portals.conf" /lopix-portals.conf --ro-bind "$(CURDIR)/session/lopix-settings.portal" /lopix-settings.portal
portal-integration-test: portal-integration-check build/app-portal-probe build/lopix-session
	$(PRIVATE) timeout 90 dbus-run-session -- python3 /portal-tests/run_suite.py

# real-backends
RB_INPUTS = src/shared/real_backends.fsc src/session/idle_sleep.fsc src/session/sleep_hold.fsc src/session/idle_settings.fsc src/session/notice.fsc src/shared/input_preferences.fsc src/settings/input_controller.fsc src/session/power_daemon.fsc tests/real_backends/run.fsc mk/suites/services/checks.mk $(SHARED_INPUTS)

.PHONY: real-backends-check real-backends-test
real-backends-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/real_backends.fsc
	$(COMPILE) --check src/settings/input_controller.fsc
	$(COMPILE) --check src/session/power_daemon.fsc
	$(COMPILE) -I tests --check tests/real_backends/run.fsc
	$(COMPILE) -I tests --check tests/real_backends/dpms.fsc

$(call test-program,real-backends-test,real_backends/run,$(RB_INPUTS))

$(call test-program,real-backends-dpms,real_backends/dpms,$(wildcard tests/integration/*.fsc) $(RB_INPUTS))

build/dpms-stand-in.so: tests/real_backends/dpms_stand_in.fsc mk/suites/services/checks.mk $(LIB_INPUTS) | build
	$(COMPILE) --shared $< -o $@

real-backends-test: real-backends-check build/real-backends-test build/real-backends-dpms build/dpms-stand-in.so build/lopix-powerd
	$(PRIVATE) timeout 45 /build/real-backends-test
	$(PRIVATE) env LD_PRELOAD=/build/dpms-stand-in.so timeout 20 /build/real-backends-dpms

# removable-media
REMOVABLE_MEDIA_INPUTS = src/shared/removable_media.fsc tests/removable_media/fixture.fsc tests/removable_media/run.fsc mk/suites/services/checks.mk $(SHARED_INPUTS)

$(call test-program,removable-media-fixture,removable_media/fixture,$(REMOVABLE_MEDIA_INPUTS))
$(call test-program,removable-media-run,removable_media/run,$(REMOVABLE_MEDIA_INPUTS))

.PHONY: removable-media-check removable-media-test
removable-media-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/removable_media.fsc
	$(COMPILE) -I tests --check tests/removable_media/fixture.fsc
	$(COMPILE) -I tests --check tests/removable_media/run.fsc
removable-media-test: removable-media-check build/removable-media-fixture build/removable-media-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/removable-media-run

# sound-service
# The sound module against a private PipeWire without any real device.
.PHONY: sound-service-test
build/sound-service: tests/audio/service.fsc $(SHARED_INPUTS) mk/suites/services/checks.mk | build
	$(COMPILE) $< -o $@
sound-service-test: build/sound-service
	@$(PRIVATE) timeout 60 dbus-run-session -- /build/sound-service

# xsettings
.PHONY: xsettings-test
xsettings-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/xsettings" /gallery \
	--setenv GDK_BACKEND x11 --setenv GSETTINGS_BACKEND memory --setenv NO_AT_BRIDGE 1
xsettings-test: build/xsettings-test
	mkdir -p build/xsettings
	$(PRIVATE) timeout 25 dbus-run-session -- /build/xsettings-test

build/xsettings-test: tests/xsettings/run.fsc $(wildcard tests/xsettings/*.fsc) tests/integration/xlib.fsc mk/suites/services/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)
