include settings-candidate.mk

LIVE_EXPIRE := live-graphite-normal-plain-expire live-silver-normal-cm-expire
LIVE_SCENES := live-graphite-normal-plain-combo live-silver-tile-cm-combo live-silver-small-plain-combo live-graphite-normal-cm-filter live-silver-tile-plain-filter live-graphite-small-cm-filter live-silver-small-plain-fit live-graphite-normal-plain-scale live-graphite-normal-plain-late live-silver-normal-cm-late live-graphite-normal-plain-peer live-silver-normal-cm-peer $(LIVE_EXPIRE) live-graphite-normal-plain-grow live-silver-normal-cm-grow live-silver-small-plain-grow live-graphite-normal-plain-held live-silver-small-plain-held
.PHONY: settings-live-scale $(LIVE_SCENES)
settings-live-scale: $(LIVE_SCENES)
$(LIVE_SCENES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(LIVE_EXPIRE): PRIVATE_EXTRA += --ro-bind "$(CURDIR)/build/live-session" /build/lopix-session
$(LIVE_EXPIRE): build/live-session
$(LIVE_SCENES): build/lopix-settings-candidate build/live-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/live-observer $(subst -, ,$(patsubst live-%,%,$@))

build/live-observer: tests/settings_live_scale/run.fsc $(wildcard tests/settings_live_scale/*.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/integration/*.fsc tests/response/*.fsc tests/workflows/driver.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-live-scale.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

build/live-session: tests/settings_live_scale/session.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) settings-live-scale.mk | build
	$(COMPILE) $< -o $@
