include Makefile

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

build/candidate-%: tests/settings_candidate/%.fsc $(wildcard tests/settings_candidate/*.fsc tests/arch_routes/* tests/integration/*.fsc tests/response/*.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-candidate.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

build/lopix-settings-candidate: src/settings/candidate.fsc $(wildcard src/settings/*.fsc) $(SHARED_INPUTS) settings-candidate.mk | build
	$(COMPILE) --check $<
	$(COMPILE) $< -o $@
