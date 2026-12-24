# Private qualification only. Each suite owns its candidate launch, namespace
# and assertions. Keep the shared build tree serial even under make -j.
.DEFAULT_GOAL := settings-milestone
.NOTPARALLEL:
include dependencies.lock

FLAGS ?= -O2 --memory=fast
mode := $(patsubst --memory=%,%,$(filter --memory=%,$(FLAGS)))
.PHONY: settings-milestone milestone-focused milestone-inputs milestone-toolkit

milestone-inputs:
	test -n "$(ORCA_ROOT)" && test -n "$(DUMMY_DRIVERS)"
	test -z "$(FICSHC)$(LOPIX_LIBS)$(SESSION_EDITOR)$(CANDIDATE_SCENES)$(PRIVATE_EXTRA)"
	test -x "$(FICSH_ROOT)/build/ficshc" && test -d "$(FICSH_ROOT)/std"
	"$(FICSH_ROOT)/build/ficshc" --version 2>&1 | grep -Ew '26\.3\.(3\.1|4\.0)'
	test -d "$(LOPIX_LIBS_REPO)" && test -s tests/arch_routes/settings-routes.tsv
	test -x "$(SERVER)" && test -x "$(COMPOSITE)" && test -x "$(XCOMPMGR)"
	test -x "$(ORCA_ROOT)/usr/bin/orca" && test -s "$(DUMMY_DRIVERS)/dummy_drv.so"
	sha256sum "$(SERVER)" "$(COMPOSITE)" "$(XCOMPMGR)" "$(ORCA_ROOT)/usr/bin/orca" "$(DUMMY_DRIVERS)/dummy_drv.so" tests/arch_routes/settings-routes.tsv

# The Settings More menu is flat. Exercise nested menus on the same pinned
# toolkit in its own runner, separate from Desktop's src-only dependency.
toolkit_tree := build/toolkit-$(LOPIX_LIBS_REV)
milestone-toolkit: milestone-inputs
	mkdir -p $(toolkit_tree)
	git -C "$(LOPIX_LIBS_REPO)" archive --format=tar $(LOPIX_LIBS_REV) > $(toolkit_tree).tar
	tar -C $(toolkit_tree) -xf $(toolkit_tree).tar
	$(MAKE) -j1 -C $(toolkit_tree) -f roles.mk MEMORY=$(mode) FLAGS='$(FLAGS)' roles-test
	$(MAKE) -j1 -C $(toolkit_tree) -f menu.mk MEMORY=$(mode) FLAGS='$(FLAGS)' menu

# Each submake is an independent prerequisite. With -k, later suites still
# collect evidence and GNU Make reports the failed aggregate.
common := startup session journey route-access candidate flows host live-scale \
          input fit validation control-voice preview-voice
extra := bare-close availability guidance
suites := $(addprefix milestone-,$(common) $(extra))
.PHONY: $(suites)
profile := focused
milestone-focused: $(addprefix milestone-,$(common))
settings-milestone: profile := extended
settings-milestone: milestone-focused milestone-toolkit $(addprefix milestone-,$(extra)) milestone-display
.PHONY: milestone-display
milestone-display: milestone-inputs
	$(MAKE) -j1 FLAGS='$(FLAGS)' -f settings-candidate.mk settings-candidate-display candidate-display-dual

# Use each suite's own aggregate unless a smaller set is specified.
focused-route-access := access-routes
focused-candidate := candidate-graphite-48-100-opaque
focused-flows := flow-routes flow-graphite-100-plain flow-silver-125-cm \
                 flow-loss flow-late flow-compete flow-expiry
focused-host := host-model fresh-graphite fresh-silver
focused-live-scale := live-silver-tile-cm-combo live-graphite-normal-cm-filter
focused-input := input-text-graphite input-map-silver-cm input-listpaste-graphite
focused-fit := fit-silver-36-125-cm
focused-validation := validation-graphite-125-plain
focused-control-voice := control-silver-cm control-off
extended-host := settings-host host-pointer
extended-preview-voice := settings-preview-voice voice-expiry

$(suites): milestone-%: milestone-inputs
	$(MAKE) -j1 FLAGS='$(FLAGS)' -f settings-$*.mk \
	    $(or $($(profile)-$*),settings-$*) $(if $(filter flows,$*),flow-stalled)
