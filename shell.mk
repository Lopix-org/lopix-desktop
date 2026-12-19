LOPIX_LIBS ?= ../lopix-libs
SHELL_COMPILE = $(COMPILE) $(if $(findstring $(LOPIX_LIBS)/src,$(COMPILE)),,-I $(LOPIX_LIBS)/src)
SHELL_INPUTS = $(SHARED_INPUTS) $(wildcard src/shell/*.fsc themes/index/*.webp) shell.mk
.PHONY: shell-check shell-test
check: shell-check
all: build/lopix-shell
build/lopix-shell: src/shell/main.fsc $(SHELL_INPUTS) | build
	$(SHELL_COMPILE) $< -o $@
build/shell-test: tests/shell/run.fsc $(SHELL_INPUTS) | build
	$(SHELL_COMPILE) $< -o $@
shell-check: $(LIB_INPUTS)
	$(SHELL_COMPILE) --check src/shell/main.fsc
	$(SHELL_COMPILE) --check tests/shell/run.fsc
shell-test: shell-check build/lopix-shell build/lopix-wm build/shell-test
	$(PRIVATE) timeout 35 /build/shell-test

.PHONY: shell-session-test
shell-session-test: shell-check build/lopix-shell build/lopix-wm build/shell-test build/lopix-session build/lopix-settings
	$(PRIVATE) timeout 35 dbus-run-session -- /build/shell-test settings
	$(PRIVATE) timeout 35 dbus-run-session -- /build/shell-test relist
	$(PRIVATE) timeout 35 dbus-run-session -- /build/shell-test pins
