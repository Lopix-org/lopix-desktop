include settings-candidate.mk

FLOW_INPUTS = $(wildcard tests/settings_flows/*.fsc tests/settings_frame_access/reader.fsc tests/arch_routes/* \
 tests/integration/*.fsc tests/response/*.fsc tests/workflows/driver.fsc \
 tests/shortcuts/product.fsc src/settings/*.fsc src/session/*.fsc) $(SHELL_INPUTS) settings-flows.mk
build/flow-test: tests/settings_flows/run.fsc $(FLOW_INPUTS) | build
	$(COMPILE) -I tests -I tests/shortcuts --check $<
	$(COMPILE) -I tests -I tests/shortcuts $< -o $@

FLOW_SCENES := $(foreach scheme,graphite silver,$(foreach scale,100 125,$(addprefix flow-$(scheme)-$(scale)-,plain cm)))
FLOW_PROBES := flow-routes flow-access flow-loss flow-late flow-compete flow-scroll flow-expiry
.PHONY: flow-scrollwait flow-slowpng flow-stalled settings-flows settings-flows-stock $(FLOW_SCENES) $(FLOW_PROBES)
settings-flows: $(FLOW_SCENES) $(FLOW_PROBES)
settings-flows-stock:
	$(MAKE) -f arch-routes.mk arch-routes
	$(MAKE) -f settings-phrases.mk settings-phrases

flow-scrollwait flow-slowpng flow-stalled $(FLOW_SCENES) $(FLOW_PROBES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite \
	--ro-bind "$(CURDIR)/build/lopix-settings-candidate" /build/lopix-settings --bind "$(CURDIR)/build/$@" /gallery
flow-scrollwait flow-slowpng flow-stalled $(FLOW_SCENES) $(FLOW_PROBES): all build/lopix-settings-candidate build/flow-test
	mkdir -p build/$@
	$(PRIVATE) timeout 240 dbus-run-session -- /build/flow-test $(subst -, ,$(patsubst flow-%,%,$@))
