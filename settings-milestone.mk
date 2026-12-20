# Private qualification only. Each suite owns its candidate launch, namespace
# and assertions. Keep the shared build tree serial even under make -j.
.DEFAULT_GOAL := settings-milestone
.NOTPARALLEL:
include dependencies.lock

FLAGS ?= -O2 --memory=fast
mode := $(patsubst --memory=%,%,$(filter --memory=%,$(FLAGS)))
run = $(MAKE) -j1 FLAGS='$(FLAGS)' -f
.PHONY: settings-milestone milestone-focused milestone-inputs milestone-menu

milestone-inputs:
	test -z "$(LOPIX_LIBS)$(SESSION_EDITOR)$(CANDIDATE_SCENES)$(PRIVATE_EXTRA)"
	test -x "$(FICSH_ROOT)/build/ficshc" && test -d "$(FICSH_ROOT)/std"
	"$(FICSH_ROOT)/build/ficshc" --version 2>&1 | grep -Fw 26.3.3.1
	test -d "$(LOPIX_LIBS_REPO)" && test -s tests/arch_routes/settings-routes.tsv
	test -x "$(SERVER)" && test -x "$(COMPOSITE)" && test -x "$(XCOMPMGR)"
	test -x "$(ORCA_ROOT)/usr/bin/orca" && test -s "$(DUMMY_DRIVERS)/dummy_drv.so"
	sha256sum "$(SERVER)" "$(COMPOSITE)" "$(XCOMPMGR)" "$(ORCA_ROOT)/usr/bin/orca" "$(DUMMY_DRIVERS)/dummy_drv.so" tests/arch_routes/settings-routes.tsv

# The Settings More menu is flat. Exercise nested menus on the same pinned
# toolkit in its own runner, separate from Desktop's src-only dependency.
menu_tree := build/menu-$(LOPIX_LIBS_REV)
milestone-menu: milestone-inputs
	mkdir -p $(menu_tree)
	git -C "$(LOPIX_LIBS_REPO)" archive --format=tar $(LOPIX_LIBS_REV) > $(menu_tree).tar
	tar -C $(menu_tree) -xf $(menu_tree).tar
	$(MAKE) -j1 -C $(menu_tree) -f menu.mk MEMORY=$(mode) FLAGS='$(FLAGS)' menu

# Run the common transactions and all three 48-route paths in every mode.
# Extend by selecting the owning suites' complete matrices in strict.
milestone-focused: milestone-inputs
	$(run) settings-startup.mk settings-startup
	$(run) settings-session.mk settings-session
	$(run) settings-journey.mk settings-journey
	$(run) settings-route-access.mk $(if $(extended),settings-route-access,access-routes)
	$(run) settings-candidate.mk $(if $(extended),settings-candidate,candidate-graphite-48-100-opaque)
	$(run) settings-flows.mk $(if $(extended),settings-flows,flow-routes flow-graphite-100-plain flow-silver-125-cm flow-loss flow-late flow-compete flow-expiry) flow-stalled
	$(run) settings-host.mk $(if $(extended),settings-host host-pointer,host-model fresh-graphite fresh-silver)
	$(run) settings-live-scale.mk $(if $(extended),settings-live-scale,live-silver-tile-cm-combo live-graphite-normal-cm-filter)
	$(run) settings-input.mk $(if $(extended),settings-input,input-text-graphite input-map-silver-cm input-listpaste-graphite)
	$(run) settings-fit.mk $(if $(extended),settings-fit,fit-silver-36-125-cm)
	$(run) settings-validation.mk $(if $(extended),settings-validation,validation-graphite-125-plain)
	$(run) settings-control-voice.mk $(if $(extended),settings-control-voice,control-silver-cm control-off)
	$(run) settings-preview-voice.mk settings-preview-voice $(if $(extended),voice-expiry)

settings-milestone: extended := yes
settings-milestone: milestone-focused milestone-menu
	$(run) settings-bare-close.mk settings-bare-close
	$(run) settings-availability.mk settings-availability
	$(run) settings-candidate.mk settings-candidate-display candidate-display-dual
