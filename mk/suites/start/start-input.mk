include Makefile

build/start-input: tests/start_input/run.fsc tests/start_input/grab.fsc tests/integration/start_spots.fsc tests/integration/xlib.fsc tests/integration/process.fsc $(SHARED_INPUTS) mk/suites/start/start-input.mk | build
	$(BUILD_TEST)

# Each case has its own bus, display and cold Shell. Use -k to collect all failures.
START_GAPS := burst 0 6 250
START_CASES := $(foreach gap,$(START_GAPS),$(foreach mode,plain composite,$(foreach key,F4 F5,start-input-$(gap)-$(mode)-$(key))))
EXTRA_CASES := $(foreach mode,plain composite,start-input-0-$(mode)-recovery start-input-0-$(mode)-full)
GUARD_SCENARIOS := session death shell held open chord overlap remap remapPaused solo soloExpiry soloHeld soloOpen soloDeath soloRemap early soloEarly
GUARD_CASES := $(foreach mode,plain composite,$(addprefix start-input-0-$(mode)-,$(GUARD_SCENARIOS)))
.PHONY: start-input-guarded $(GUARD_CASES)
start-input-guarded: $(GUARD_CASES)
.PHONY: start-input-extra $(EXTRA_CASES) start-input-delayed start-input-rapid $(START_CASES)
start-input-extra: $(EXTRA_CASES)
start-input-delayed: $(filter start-input-250-%,$(START_CASES))
start-input-rapid: $(filter-out start-input-250-%,$(START_CASES))

INPUT_CASES := $(START_CASES) $(EXTRA_CASES) $(GUARD_CASES)
COMPOSITE_CASES := $(filter $(foreach gap,$(START_GAPS),start-input-$(gap)-composite-%),$(INPUT_CASES))
$(COMPOSITE_CASES): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(INPUT_CASES): build/start-input build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	$(PRIVATE) timeout 25 dbus-run-session -- /build/start-input $(wordlist 3,5,$(subst -, ,$@))

.PHONY: start-input-sync start-input-async
start-input-sync start-input-async: build/start-input
	$(PRIVATE) timeout 10 dbus-run-session -- /build/start-input 0 plain $(word 3,$(subst -, ,$@))
