include settings-candidate.mk

READ_PHASES := launch focus
READ_DOMAINS := GetWorkspaces GetShortcuts https directory plain DisplayProfile
READ_CASES := $(foreach p,$(READ_PHASES),reads-$(p)-control-none reads-$(p)-omit-GetWorkspaces $(addprefix reads-$(p)-delay-,$(READ_DOMAINS)))
READ_CASES += reads-focus-replace-GetWorkspaces reads-focus-stale-GetWorkspaces reads-focus-late-GetWorkspaces reads-launch-pair-GetWorkspaces reads-focus-pair-GetWorkspaces
READ_CM := $(addprefix cm-,reads-launch-control-none reads-focus-control-none reads-launch-omit-GetWorkspaces reads-focus-delay-GetWorkspaces)
.PHONY: settings-reads-composite $(READ_CM)
settings-reads-composite: $(READ_CM)
.PHONY: settings-reads $(READ_CASES)
settings-reads: $(READ_CASES)

build/reads-test: tests/settings_reads/run.fsc $(wildcard tests/settings_reads/*.fsc tests/arch_routes/state.fsc tests/settings_flows/native.fsc tests/settings_frame_access/reader.fsc tests/integration/*.fsc tests/response/*.fsc tests/workflows/driver.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-reads.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

$(READ_CASES) $(READ_CM): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
$(READ_CM): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
$(READ_CASES) $(READ_CM): build/reads-test build/lopix-settings-candidate build/lopix-wm
	mkdir -p build/$@
	$(PRIVATE) timeout 20 dbus-run-session -- /build/reads-test $(subst -, ,$(patsubst reads-%,%,$(patsubst cm-%,%,$@)))
