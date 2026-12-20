include Makefile

TIMING_CASES := $(foreach c,plain cm,$(foreach s,graphite silver,$(foreach e,stock native,timing-$(e)-$(s)-$(c))))
TIMING_PROBES := $(foreach p,idle swift,$(foreach c,plain cm,$(foreach s,graphite silver,$(p)-native-$(s)-$(c))))
.PHONY: settings-timing $(TIMING_PROBES) $(TIMING_CASES)
.NOTPARALLEL: settings-timing
settings-timing: $(TIMING_CASES)

build/timing-stock: private TIMING_ENTRY = src/settings/main.fsc
build/timing-native: private TIMING_ENTRY = src/settings/candidate.fsc
build/timing-stock build/timing-native: $(wildcard src/settings/*.fsc src/settings/modules/*.fsc) $(SHARED_INPUTS) settings-timing.mk | build
	$(COMPILE) $(TIMING_ENTRY) -o $@

build/timing-observer: tests/settings_timing/run.fsc $(wildcard tests/settings_timing/*.fsc tests/integration/*.fsc tests/arch_accent/*.fsc tests/workflows/*.fsc tests/settings_flows/*.fsc tests/response/*.fsc tests/capacity/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-timing.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

$(TIMING_CASES) $(TIMING_PROBES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(TIMING_CASES) $(TIMING_PROBES): build/timing-stock build/timing-native build/timing-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 90 dbus-run-session -- /build/timing-observer $(subst -, ,$@)
