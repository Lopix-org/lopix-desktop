include Makefile

QUICK_POWER_QA_INPUTS = tests/quick_power_qa/run.fsc tests/battery/mock.fsc \
	tests/power_profiles/fixture.fsc quick-power-qa.mk $(SHARED_INPUTS) \
	$(wildcard tests/integration/*.fsc)

build/battery-mock: tests/battery/mock.fsc $(QUICK_POWER_QA_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/power-profiles-fixture: tests/power_profiles/fixture.fsc $(QUICK_POWER_QA_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

build/quick-power-qa-test: tests/quick_power_qa/run.fsc $(QUICK_POWER_QA_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

QUICK_POWER_QA_BINS = build/quick-power-qa-test build/battery-mock build/power-profiles-fixture \
	build/lopix-shell build/lopix-wm build/lopix-session build/lopix-settings

.PHONY: quick-power-qa-check quick-power-qa-controls quick-power-qa-controls-cm quick-power-qa-premount \
	quick-power-qa-premount-cm quick-power-qa-positive-plain \
	quick-power-qa-positive-cm quick-power-qa quick-power-qa-test

quick-power-qa-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/quick_power_qa/run.fsc
	$(COMPILE) -I tests --check tests/battery/mock.fsc
	$(COMPILE) -I tests --check tests/power_profiles/fixture.fsc

quick-power-qa-controls: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-power-qa-gallery/controls" /gallery
quick-power-qa-controls: $(QUICK_POWER_QA_BINS)
	mkdir -p build/quick-power-qa-gallery/controls
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-power-qa-test controls

quick-power-qa-controls-cm: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-power-qa-gallery/controls-cm" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
quick-power-qa-controls-cm: $(QUICK_POWER_QA_BINS)
	mkdir -p build/quick-power-qa-gallery/controls-cm
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-power-qa-test controls

quick-power-qa-premount: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-power-qa-gallery/premount" /gallery
quick-power-qa-premount: $(QUICK_POWER_QA_BINS)
	mkdir -p build/quick-power-qa-gallery/premount
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-power-qa-test premount

quick-power-qa-premount-cm: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-power-qa-gallery/premount-cm" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
quick-power-qa-premount-cm: $(QUICK_POWER_QA_BINS)
	mkdir -p build/quick-power-qa-gallery/premount-cm
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-power-qa-test premount

quick-power-qa-positive-plain: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-power-qa-gallery/positive-plain" /gallery
quick-power-qa-positive-plain: $(QUICK_POWER_QA_BINS)
	mkdir -p build/quick-power-qa-gallery/positive-plain
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-power-qa-test positive

quick-power-qa-positive-cm: PRIVATE_EXTRA = --bind "$(CURDIR)/build/quick-power-qa-gallery/positive-cm" /gallery \
	--ro-bind "$(abspath $(COMPOSITE))" /composite
quick-power-qa-positive-cm: $(QUICK_POWER_QA_BINS)
	mkdir -p build/quick-power-qa-gallery/positive-cm
	$(PRIVATE) timeout 180 dbus-run-session -- /build/quick-power-qa-test positive

quick-power-qa: quick-power-qa-check quick-power-qa-controls
quick-power-qa-test: quick-power-qa-check quick-power-qa-controls quick-power-qa-controls-cm \
	quick-power-qa-positive-plain quick-power-qa-positive-cm
