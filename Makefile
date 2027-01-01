ifndef LOPIX_DESKTOP_INCLUDED
LOPIX_DESKTOP_INCLUDED := 1

.DEFAULT_GOAL := all
# The explicit FicshScript rules need no built-in suffix search.
.SUFFIXES:
.PHONY: all check test integration clean
all: build/lopix-wm build/lopix-session build/lopix-settings build/lopix-shell build/lopix-open-with

include mk/common/compiler.mk
include mk/common/sandbox.mk
include mk/common/tests.mk
include mk/programs/desktop.mk
include mk/programs/session.mk
include mk/programs/capture.mk
include mk/programs/shell.mk
include mk/fixtures/shared.mk

build/policy: tests/policy.fsc src/wm/policy.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@
build/wm-test: tests/integration/run.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/integration/run.fsc
	$(COMPILE) --check src/main.fsc
	$(COMPILE) --check tests/policy.fsc
test: check build/policy
	build/policy
clean:
	rm -rf build

.PHONY: integration-composite
integration: build/lopix-wm build/wm-test
	$(PRIVATE) timeout 40 dbus-run-session -- /build/wm-test
integration-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
# Longer: its windows draw nothing, and each drag waits for that once.
integration-composite: build/lopix-wm build/wm-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/wm-test composite

SESSION_DRIVER := build/settings-session-test
SESSION_TIMEOUT := 100
session-integration session-recovery: private PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery

# Only the editor input profile changes. Keep the same entry point and Session fixtures.
NATIVE_SESSION_PROFILE = -I tests -I tests/shortcuts --overlay tests/session/profile.fsc tests/settings_session/native.fsc
build/settings-session-test: tests/session/run.fsc tests/settings_frame_access/reader.fsc tests/settings_collection_parity/ui.fsc tests/shortcuts/product.fsc \
    $(wildcard tests/settings_session/*.fsc tests/session/*.fsc tests/integration/*.fsc tests/response/*.fsc tests/workflows/*.fsc src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $(NATIVE_SESSION_PROFILE) --check $<
	$(COMPILE) $(NATIVE_SESSION_PROFILE) $< -o $@

# The short-preview child always re-enters through /build/session-test.
build/session-test: tests/session/run.fsc $(wildcard tests/session/*.fsc src/session/*.fsc) $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

.PHONY: session-check session-integration
check: session-check
session-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/main.fsc
	$(COMPILE) --check $(SETTINGS_ENTRY)
	$(COMPILE) --check tests/session/run.fsc
	$(COMPILE) $(NATIVE_SESSION_PROFILE) --check tests/session/run.fsc

.PHONY: session-recovery
session-recovery: build/lopix-wm build/lopix-shell
session-integration session-recovery: build/lopix-session build/lopix-settings build/session-test $(SESSION_DRIVER)
	mkdir -p build/$@
	$(PRIVATE) timeout $(SESSION_TIMEOUT) dbus-run-session -- /$(SESSION_DRIVER) $(if $(filter session-recovery,$@),recovery)

include mk/suites/shell/shell.mk
include feature-suites.mk
include keyring-agent.mk

endif
