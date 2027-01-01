include Makefile

# open-with
.PHONY: open-with-test
build/open-with-test: tests/open_with/run.fsc tests/shortcuts/product.fsc tests/reader/reader.fsc $(SHARED_INPUTS) mk/suites/shell/checks.mk | build
	$(COMPILE) -I tests/shortcuts -I tests/reader $< -o $@
open-with-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/open-with-gallery" /gallery --setenv XDG_CONFIG_HOME /tmp/config --setenv XDG_CONFIG_DIRS /tmp/etc \
	--setenv XDG_DATA_HOME /tmp/data --setenv XDG_DATA_DIRS /tmp/share --setenv XDG_CACHE_HOME /tmp/cache \
	--ro-bind "$(abspath $(COMPOSITE))" /composite --dir /tmp/share --ro-bind /usr/share/mime /tmp/share/mime --setenv GIO_USE_VFS local --setenv XDG_CURRENT_DESKTOP Lopix
open-with-test: all build/lopix-open-with build/open-with-test build/hang-report
	mkdir -p build/open-with-gallery
	$(call WATCHED,30) /build/open-with-test
	$(call WATCHED,30) /build/open-with-test light
	$(call WATCHED,30) /build/open-with-test compact
	$(call WATCHED,60) /build/open-with-test choices

# quick-bluetooth
QUICK_BT_DIR = tests/quick_bluetooth
QUICK_BT_INPUTS = $(wildcard $(QUICK_BT_DIR)/*.fsc) tests/bluetooth/fixture.fsc \
	tests/ux/hardware.fsc mk/suites/shell/checks.mk $(SHARED_INPUTS) $(wildcard tests/integration/*.fsc) \
	$(SHELL_INPUTS)

build/quick-bluetooth-test: $(QUICK_BT_DIR)/run.fsc $(QUICK_BT_INPUTS) | build
	$(BUILD_TEST)

QUICK_BT_BINS = build/quick-bluetooth-test build/bluetooth-fixture

.PHONY: quick-bluetooth-check quick-bluetooth-test quick-bluetooth

quick-bluetooth-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check $(QUICK_BT_DIR)/run.fsc
	$(COMPILE) -I tests --check tests/bluetooth/fixture.fsc
	$(COMPILE) --check src/shell/quick_bluetooth.fsc
	$(COMPILE) --check src/shell/bluetooth_agent.fsc
	$(COMPILE) --check src/shell/status_bluetooth.fsc

quick-bluetooth-test: quick-bluetooth-check $(QUICK_BT_BINS)
	$(PRIVATE) timeout 60 dbus-run-session -- /build/quick-bluetooth-test

quick-bluetooth: quick-bluetooth-test

# quick-power
QUICK_POWER_INPUTS = src/shell/quick_power.fsc \
	tests/quick_power/run.fsc \
	tests/battery/mock.fsc tests/power_profiles/fixture.fsc \
	mk/suites/shell/checks.mk $(SHARED_INPUTS)

build/quick-power-run: tests/quick_power/run.fsc $(QUICK_POWER_INPUTS) | build
	$(COMPILE) --check src/shell/quick_power.fsc
	$(COMPILE) -I tests --check tests/quick_power/run.fsc
	$(COMPILE) -I tests tests/quick_power/run.fsc -o $@

.PHONY: quick-power-check quick-power-test
quick-power-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shell/quick_power.fsc
	$(COMPILE) -I tests --check tests/battery/mock.fsc
	$(COMPILE) -I tests --check tests/power_profiles/fixture.fsc
	$(COMPILE) -I tests --check tests/quick_power/run.fsc

quick-power-test: quick-power-check build/battery-mock build/power-profiles-fixture build/quick-power-run
	$(PRIVATE) timeout 90 dbus-run-session -- /build/quick-power-run

# shell-resize-qa
RESIZE_COMPOSITE := resize-qa resize-qa-early resize-qa-immediate resize-qa-painted
RESIZE_CASES := resize-qa-negative $(RESIZE_COMPOSITE)
.PHONY: $(RESIZE_CASES)
RESIZE_GALLERY ?= $(CURDIR)/build/resize-qa
$(RESIZE_CASES): build/lopix-shell build/lopix-wm build/shell-test build/lopix-settings
	mkdir -p "$(RESIZE_GALLERY)/$@"
	$(PRIVATE) timeout 60 dbus-run-session -- /build/shell-test $(if $(filter $(RESIZE_COMPOSITE),$@),composite,resize)
$(RESIZE_CASES): PRIVATE_EXTRA = --bind "$(RESIZE_GALLERY)/$@" /gallery --setenv LOPIX_RESIZE_CONTROLS 1
$(RESIZE_COMPOSITE): PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
resize-qa-negative: PRIVATE_EXTRA += --setenv LOPIX_RESIZE_WRONG_TARGET 1
resize-qa-early: PRIVATE_EXTRA += --setenv LOPIX_RESIZE_EARLY 1
resize-qa-immediate: PRIVATE_EXTRA += --setenv LOPIX_RESIZE_IMMEDIATE 1
resize-qa-painted: PRIVATE_EXTRA += --setenv LOPIX_RESIZE_PAINTED 1

# shell-theme
.PHONY: shell-theme-test
shell-theme-test: PRIVATE_EXTRA = --bind "$(CURDIR)/build/shell-theme-gallery" /gallery
shell-theme-test: build/lopix-session build/lopix-wm build/lopix-shell build/shell-theme-test build/hang-report
	mkdir -p build/shell-theme-gallery
	$(call WATCHED,45) /build/shell-theme-test
	$(call WATCHED,45) /build/shell-theme-test narrow

$(call test-program,shell-theme-test,shell_theme/run,$(wildcard tests/integration/*.fsc) tests/response/close.fsc mk/suites/shell/checks.mk)
