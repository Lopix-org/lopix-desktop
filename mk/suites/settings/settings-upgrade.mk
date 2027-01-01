include Makefile

# PREVIOUS is a separately built, pre-switch archive in the same memory mode.
PREVIOUS ?= ../old/build
UPGRADE_CASES := upgrade-opaque upgrade-composite
.PHONY: settings-upgrade $(UPGRADE_CASES)
settings-upgrade: $(UPGRADE_CASES)
$(UPGRADE_CASES): PRIVATE_EXTRA = --ro-bind "$(abspath $(PREVIOUS))" /previous \
    --bind "$(CURDIR)/build/$@" /gallery \
    $(if $(filter upgrade-composite,$@),--ro-bind "$(abspath $(COMPOSITE))" /composite)
$(UPGRADE_CASES): build/upgrade-test build/lopix-wm build/lopix-shell build/lopix-session build/lopix-settings
	mkdir -p build/$@
	sha256sum $(foreach dir,$(PREVIOUS) build,$(addprefix $(dir)/lopix-,session wm shell settings))
	$(PRIVATE) timeout 120 dbus-run-session -- /build/upgrade-test

build/upgrade-test: tests/settings_upgrade/run.fsc $(wildcard tests/integration/*.fsc tests/response/*.fsc tests/workflows/*.fsc tests/arch_routes/*.fsc tests/settings_flows/*.fsc src/session/*.fsc) $(SHARED_INPUTS) mk/suites/settings/settings-upgrade.mk | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)
