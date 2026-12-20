include settings-candidate.mk

GUIDANCE_SCENES := guidance-graphite-100 guidance-silver-125 guidance-silver-fit
.PHONY: settings-guidance $(GUIDANCE_SCENES)
settings-guidance: $(GUIDANCE_SCENES)
$(GUIDANCE_SCENES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
$(GUIDANCE_SCENES): build/lopix-settings-candidate build/guidance-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 50 dbus-run-session -- /build/guidance-observer $(subst -, ,$(patsubst guidance-%,%,$@))

build/guidance-observer: tests/settings_guidance/run.fsc tests/settings_route_access/target.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-guidance.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
