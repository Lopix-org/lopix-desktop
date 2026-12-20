include settings-candidate.mk

FIT_TARGETS := $(addprefix fit-,$(CANDIDATE_SCENES) silver-36-125-opaque silver-48-125-cm)
.PHONY: settings-fit $(FIT_TARGETS)
settings-fit: $(FIT_TARGETS)

$(FIT_TARGETS): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(FIT_TARGETS): build/lopix-settings-candidate build/fit-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/fit-observer $(subst -, ,$(patsubst fit-%,%,$@))

build/fit-observer: tests/settings_fit/observer.fsc tests/settings_flows/native.fsc tests/settings_body/reader.fsc tests/arch_routes/reader.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-fit.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
