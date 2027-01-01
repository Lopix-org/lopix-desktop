include mk/suites/settings/settings-candidate.mk

# settings-action-recovery
# Late and lost replies are in quick: tests/settings_action_recovery/replies.fsc.

.PHONY: settings-action-recovery
RECOVERY_SOURCES := $(wildcard tests/settings_action_recovery/*.fsc tests/shortcuts/*.fsc tests/integration/*.fsc tests/settings_collection_parity/ui.fsc tests/settings_frame_access/reader.fsc)

.PHONY: recovery-owner-keys
settings-action-recovery: recovery-owner-keys
build/recovery-owner: tests/settings_action_recovery/owner.fsc $(RECOVERY_SOURCES) mk/suites/settings/settings-candidate-checks.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@
recovery-owner-keys: PRIVATE_EXTRA = --setenv keys 1 $(NATIVE_BIND)
recovery-owner-keys: all build/lopix-settings-candidate build/lopix-shell build/recovery-owner
	$(PRIVATE) timeout 45 dbus-run-session -- /build/recovery-owner

# settings-bare-close
BARE := bare-graphite-100-plain bare-silver-100-cm bare-graphite-125-cm bare-silver-125-plain \
        bare-graphite-100-managed bare-silver-125-managedcm
.PHONY: settings-bare-close $(BARE)
settings-bare-close: $(BARE)

build/bare-test: tests/settings_bare_close/run.fsc $(wildcard tests/settings_body/reader.fsc tests/settings_frame_access/reader.fsc tests/settings_host/pointer.fsc tests/settings_journey/startup.fsc tests/settings_flows/native.fsc tests/arch_routes/*.fsc tests/integration/*.fsc tests/response/*.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-candidate-checks.mk | build
	$(CHECKED_TEST)

$(BARE): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	$(READER_ENV) \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(filter %cm,$(BARE)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(BARE): BARE_ARGS = $(subst -, ,$(patsubst bare-%,%,$@))
$(BARE): build/bare-test build/lopix-settings-candidate build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/bare-test $(BARE_ARGS)

# settings-input
INPUT := $(addprefix input-text-,graphite silver graphite-cm silver-cm)
.PHONY: settings-input $(INPUT)
settings-input: $(INPUT)

build/input-observer: tests/settings_input/observer.fsc $(wildcard tests/settings_input/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc) mk/suites/settings/settings-candidate-checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

$(INPUT): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --setenv $(word 2,$(subst -, ,$@)) 1
$(filter %-cm,$(INPUT)): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(filter %silver %silver-cm,$(INPUT)): PRIVATE_EXTRA += --setenv SILVER 1
$(INPUT): build/input-observer build/lopix-settings-candidate build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 75 dbus-run-session -- /build/input-observer

# settings-narrow
NARROW_INPUTS := $(wildcard tests/settings_narrow/*.fsc tests/settings_flows/*.fsc tests/arch_routes/*.fsc \
    tests/integration/*.fsc tests/response/*.fsc tests/settings_decision/reader.fsc tests/settings_frame_access/reader.fsc \
    tests/workflows/driver.fsc tests/shortcuts/product.fsc src/session/*.fsc)
build/narrow-observer: tests/settings_narrow/run.fsc $(NARROW_INPUTS) $(SHARED_INPUTS) mk/suites/settings/settings-candidate-checks.mk | build
	$(CHECKED_SHORTCUT_TEST)

NARROW_SCENES := narrow-graphite-311-plain narrow-graphite-319-cm narrow-graphite-320-plain narrow-graphite-324-cm narrow-silver-320-cm
.PHONY: settings-narrow $(NARROW_SCENES)
settings-narrow: $(NARROW_SCENES)
$(NARROW_SCENES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(NARROW_SCENES): build/lopix-settings-candidate build/narrow-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/narrow-observer $(subst -, ,$(patsubst narrow-%,%,$@))

# settings-reader-start
build/reader-button: tests/settings_reopen/button.fsc mk/suites/settings/settings-candidate-checks.mk | build
	$(COMPILE) $< -o $@

build/reader-start: tests/settings_reader_start/run.fsc tests/settings_reopen/start_row.fsc $(wildcard tests/settings_journey/startup.fsc tests/settings_host/*.fsc tests/settings_frame_access/*.fsc tests/settings_route_access/trace.fsc tests/integration/*.fsc tests/workflows/*.fsc tests/settings_flows/*.fsc tests/response/*.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-candidate-checks.mk | build
	$(CHECKED_TEST)

START_ROWS := start-desktop start-gtk pair-desktop pair-gtk
.PHONY: $(START_ROWS) reader-start-build
reader-start-build: build/lopix-settings build/lopix-wm build/lopix-session build/lopix-shell $(NATIVE_SETTINGS) build/reader-button build/reader-start

$(START_ROWS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery \
	$(NATIVE_BIND) \
	$(READER_ENV) \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--setenv GDK_BACKEND x11 --setenv GSK_RENDERER cairo --setenv LIBGL_ALWAYS_SOFTWARE 1 --setenv TZ UTC
start-gtk pair-gtk: PRIVATE_EXTRA += --setenv GTK_CONTROL 1
$(START_ROWS): reader-start-build
	rm -rf build/$@
	mkdir -p build/$@
	$(PRIVATE) timeout -k 3 45 dbus-run-session -- /build/reader-start >build/$@/stdout 2>build/$@/stderr

# settings-references
SCENES := candidate-graphite-48-100-opaque candidate-silver-36-125-cm
$(SCENES): PRIVATE_EXTRA += --dir /measure
# The frozen observer launches the experimental filename. Bind the selected
# native artifact there without changing the observer or the approved images.
$(filter candidate-%,$(SCENES)): $(NATIVE_SETTINGS)
$(filter candidate-%,$(SCENES)): PRIVATE_EXTRA += $(if $(filter-out build/lopix-settings-candidate,$(NATIVE_SETTINGS)),--ro-bind "$(abspath $(NATIVE_SETTINGS))" /build/lopix-settings-candidate)
build/candidate-observer: tests/settings_references/measure.fsc

.PHONY: settings-references settings-references-check
settings-references: $(SCENES)

settings-references settings-references-check: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/settings_references/approved" /approved \
	--ro-bind "$(CURDIR)/tests/settings_references/approved.sha256" /approved.sha256
settings-references settings-references-check: build/settings-reference-check
	$(PRIVATE) /build/settings-reference-check
	$(PRIVATE) env -C /approved sha256sum --strict --check /approved.sha256

build/settings-reference-check: tests/settings_references/check.fsc $(SHARED_INPUTS) mk/suites/settings/settings-candidate-checks.mk | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

# settings-route-access
build/route-access: tests/settings_route_access/run.fsc $(wildcard tests/settings_route_access/*.fsc tests/settings_flows/*.fsc tests/arch_routes/* tests/settings_frame_access/reader.fsc tests/integration/*.fsc tests/response/*.fsc tests/shortcuts/product.fsc tests/workflows/driver.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-candidate-checks.mk | build
	$(CHECKED_SHORTCUT_TEST)

ACCESS_SCENES := $(foreach scheme,graphite silver,$(foreach scale,100 125,$(addprefix access-$(scheme)-$(scale)-,plain cm)))
ACCESS_PATHS := access-direct access-filter access-start
ACCESS_RUNS := $(ACCESS_PATHS) access-dual access-speech access-search access-cli $(ACCESS_SCENES)
.PHONY: settings-route-access access-routes $(ACCESS_RUNS)
settings-route-access: $(ACCESS_RUNS)
access-routes: $(ACCESS_PATHS)
$(ACCESS_RUNS): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite \
	$(NATIVE_BIND) --bind "$(CURDIR)/build/$@" /gallery
access-dual: PRIVATE_EXTRA += --dir /var/lib/xkb --tmpfs /etc/X11 --tmpfs /usr/share/X11/xorg.conf.d \
	--dir /etc/X11/xorg.conf.d --ro-bind "$(CURDIR)/tests/display_drivers/dummy.conf" /etc/X11/xorg.conf \
	--tmpfs /usr/lib/xorg/modules/xlibre-25/drivers \
	--ro-bind "$(DUMMY_DRIVERS)/dummy_drv.so" /usr/lib/xorg/modules/xlibre-25/drivers/dummy_drv.so
access-speech access-search access-cli: PRIVATE_EXTRA += \
	$(READER_ENV) \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
$(ACCESS_RUNS): all $(NATIVE_SETTINGS) build/route-access
	mkdir -p build/$@
	rm -f build/$@/orca.log build/$@/actions.log build/$@/bus.log
	$(PRIVATE) timeout 240 dbus-run-session -- /build/route-access $(subst -, ,$(patsubst access-%,%,$@))

# settings-session
SESSION_EDITOR ?= $(NATIVE_SETTINGS)
SESSION_CASES := settings-session-composite settings-session-integration settings-session-recovery
.PHONY: settings-session $(SESSION_CASES)
settings-session: $(SESSION_CASES)
$(SESSION_CASES): PRIVATE_EXTRA = \
    $(if $(filter-out build/lopix-settings,$(SESSION_EDITOR)),--ro-bind "$(abspath $(SESSION_EDITOR))" /build/lopix-settings) \
    $(if $(filter settings-session-composite,$@),--ro-bind "$(abspath $(COMPOSITE))" /composite) \
    --bind "$(CURDIR)/build/$@" /gallery
# The read-only build mount needs an existing bind destination on clean exports.
$(SESSION_CASES): build/lopix-settings $(SESSION_EDITOR) build/settings-session-test build/session-test build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 100 dbus-run-session -- /build/settings-session-test $(if $(filter settings-session-recovery,$@),recovery)
