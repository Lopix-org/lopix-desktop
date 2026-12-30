ifeq ($(SHELL_MK_INCLUDED),)
SHELL_MK_INCLUDED := 1
ifeq ($(COMPILE),)
include Makefile
endif
LOPIX_LIBS ?= ../lopix-libs
SHELL_COMPILE = $(COMPILE) $(if $(findstring $(LOPIX_LIBS)/src,$(COMPILE)),,-I $(LOPIX_LIBS)/src)
SHELL_INPUTS = $(SHARED_INPUTS) $(wildcard src/shell/*.fsc themes/index/*.webp) src/settings/popup_surface.fsc shell.mk \
	$(addprefix src/session/,bus_output.fsc lifecycle_ctl.fsc lifecycle_check.fsc lock_ctl.fsc lock_coordinator.fsc session_lifecycle.fsc)
.PHONY: shell-check shell-test
check: shell-check
all: build/lopix-shell build/lopix-open-with
build/lopix-open-with: src/shell/open_with/main.fsc $(wildcard src/shell/open_with/*.fsc) src/settings/apps.fsc src/settings/placement.fsc $(SHARED_INPUTS) shell.mk | build
	$(COMPILE) $< -o $@
build/lopix-shell: src/shell/main.fsc $(SHELL_INPUTS) | build
	$(SHELL_COMPILE) $< -o $@
build/shell-test: tests/shell/run.fsc tests/task_menu/xmenu.fsc tests/live/harness.fsc tests/shell/keyboard_test.fsc $(wildcard tests/integration/*.fsc) $(wildcard src/settings/*.fsc) $(SHELL_INPUTS) | build
	$(SHELL_COMPILE) -I tests $< -o $@
shell-check: $(LIB_INPUTS)
	$(SHELL_COMPILE) --check src/shell/main.fsc
	$(SHELL_COMPILE) -I tests --check tests/shell/run.fsc
shell-test: shell-check build/lopix-shell build/lopix-wm build/shell-test
	$(PRIVATE) timeout 35 /build/shell-test

.PHONY: shell-session-test
shell-session-test: shell-check build/lopix-shell build/lopix-wm build/shell-test build/lopix-session build/lopix-settings build/hang-report
	$(call WATCHED,35) /build/shell-test settings
	$(call WATCHED,35) /build/shell-test relist
	$(call WATCHED,35) /build/shell-test pins

.PHONY: shell-resize shell-resize-composite
shell-test: shell-resize
integration-composite: shell-resize-composite
shell-resize: build/lopix-shell build/lopix-wm build/shell-test
	$(PRIVATE) timeout 60 /build/shell-test resize
shell-resize-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
shell-resize-composite: build/lopix-shell build/lopix-wm build/shell-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/shell-test composite

.PHONY: shell-keyboard
shell-session-test: shell-keyboard
shell-session-test: shell-search
.PHONY: shell-search
shell-search: build/lopix-shell build/lopix-wm build/shell-test build/lopix-session build/lopix-settings
	$(PRIVATE) timeout 35 dbus-run-session -- /build/shell-test search
	$(PRIVATE) timeout 35 dbus-run-session -- /build/shell-test narrow

shell-keyboard: build/lopix-shell build/lopix-wm build/shell-test build/lopix-session build/lopix-settings
	$(PRIVATE) timeout 35 dbus-run-session -- /build/shell-test keyboard

.PHONY: shell-layout
shell-session-test: shell-layout
shell-layout: build/lopix-shell build/lopix-wm build/shell-test build/lopix-session
	$(PRIVATE) timeout 35 dbus-run-session -- /build/shell-test layout

endif
