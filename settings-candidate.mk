include Makefile

# Native observers exercise the actual public sibling by default. In a
# diagnosis build keep their separate native subject available.
NATIVE_SETTINGS ?= $(if $(filter legacy,$(SETTINGS_HOST)),build/lopix-settings-candidate,build/lopix-settings)
NATIVE_BIND = $(if $(filter-out build/lopix-settings,$(NATIVE_SETTINGS)),--ro-bind "$(abspath $(NATIVE_SETTINGS))" /build/lopix-settings)

# Stock suites replace the same sibling as native observers. Serialize mixed
# goals and restore the public host even if a diagnostic fails. The legacy
# submake runs the original suite directly, without another selector change.
ifneq ($(filter settings-flows-stock settings-search-stock parity-stock settings-shell-parity,$(MAKECMDGOALS)),)
.NOTPARALLEL:
endif
define run_stock
status=0; $(MAKE) -f $(1) SETTINGS_HOST=legacy $@ || status=$$?; \
$(MAKE) SETTINGS_HOST=native build/lopix-settings && exit $$status
endef

.PHONY: settings-candidate
CANDIDATE_SCENES ?= graphite-48-100-opaque graphite-48-125-cm graphite-36-100-cm graphite-36-125-opaque \
               silver-48-100-cm silver-48-125-opaque silver-36-100-opaque silver-36-125-cm
CANDIDATE_TARGETS := $(addprefix candidate-,$(CANDIDATE_SCENES))
.PHONY: $(CANDIDATE_TARGETS)
settings-candidate: $(CANDIDATE_TARGETS)

$(CANDIDATE_TARGETS): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(CANDIDATE_TARGETS): build/lopix-settings-candidate build/candidate-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 150 dbus-run-session -- /build/candidate-observer $(subst -, ,$(patsubst candidate-%,%,$@))

build/candidate-%: tests/settings_candidate/%.fsc $(wildcard tests/settings_candidate/*.fsc tests/arch_routes/* tests/integration/*.fsc tests/response/*.fsc src/settings/*.fsc src/settings/modules/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-candidate.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

build/lopix-settings-candidate: src/settings/candidate.fsc $(SETTINGS_INPUTS) settings-candidate.mk | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@

CANDIDATE_DISPLAY := candidate-display-graphite-48-100-opaque candidate-display-silver-48-125-cm \
                     candidate-display-graphite-36-125-cm candidate-display-silver-36-100-opaque
.PHONY: settings-candidate-display $(CANDIDATE_DISPLAY)
settings-candidate-display: $(CANDIDATE_DISPLAY)
$(CANDIDATE_DISPLAY): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(CANDIDATE_DISPLAY): build/lopix-settings-candidate build/candidate-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/candidate-observer $(subst -, ,$(patsubst candidate-display-%,%,$@)) display

.PHONY: candidate-display-dual
candidate-display-dual: PRIVATE_EXTRA = --dir /var/lib/xkb --tmpfs /etc/X11 --tmpfs /usr/share/X11/xorg.conf.d \
	--dir /etc/X11/xorg.conf.d --ro-bind "$(CURDIR)/tests/display_drivers/dummy.conf" /etc/X11/xorg.conf \
	--tmpfs /usr/lib/xorg/modules/xlibre-25/drivers \
	--ro-bind "$(DUMMY_DRIVERS)/dummy_drv.so" /usr/lib/xorg/modules/xlibre-25/drivers/dummy_drv.so \
	--bind "$(CURDIR)/build/$@" /gallery
candidate-display-dual: build/lopix-settings-candidate build/candidate-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/candidate-observer graphite 48 100 opaque dual
