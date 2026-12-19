include Makefile

build/start-input: tests/start_input/run.fsc tests/start_input/grab.fsc tests/integration/xlib.fsc tests/integration/process.fsc $(SHARED_INPUTS) start-input.mk | build
	$(COMPILE) -I tests $< -o $@

# Each case has its own bus, display and cold Shell. Use -k to collect all failures.
START_CASES := $(foreach gap,burst 0 6 250,$(foreach mode,plain composite,$(foreach key,F4 F5,start-input-$(gap)-$(mode)-$(key))))
EXTRA_CASES := $(foreach mode,plain composite,start-input-0-$(mode)-recovery start-input-0-$(mode)-full)
.PHONY: start-input-extra $(EXTRA_CASES) start-input-delayed start-input-rapid $(START_CASES)
start-input-extra: $(EXTRA_CASES)
start-input-delayed: $(filter start-input-250-%,$(START_CASES))
start-input-rapid: $(filter-out start-input-250-%,$(START_CASES))

$(filter %-composite-F4 %-composite-F5 %-composite-recovery %-composite-full,$(START_CASES) $(EXTRA_CASES)): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(START_CASES) $(EXTRA_CASES): build/start-input build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	$(PRIVATE) timeout 25 dbus-run-session -- /build/start-input $(wordlist 3,5,$(subst -, ,$@))

.PHONY: start-input-sync start-input-async
start-input-sync start-input-async: build/start-input
	$(PRIVATE) timeout 10 dbus-run-session -- /build/start-input 0 plain $(word 3,$(subst -, ,$@))
