include Makefile

.PHONY: settings-commands
COMMANDS_SCENES ?= graphite-48-100-opaque graphite-48-125-cm graphite-36-100-cm graphite-36-125-opaque \
               silver-48-100-cm silver-48-125-opaque silver-36-100-opaque silver-36-125-cm graphite-48-200-cm silver-48-200-opaque
COMMANDS_TARGETS := $(addprefix commands-,$(COMMANDS_SCENES))
.PHONY: $(COMMANDS_TARGETS)
settings-commands: $(COMMANDS_TARGETS)

$(COMMANDS_TARGETS): PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite --bind "$(CURDIR)/build/$@" /gallery
$(COMMANDS_TARGETS): build/commands-client build/commands-observer build/lopix-session build/lopix-wm build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 75 dbus-run-session -- /build/commands-observer $(subst -, ,$(patsubst commands-%,%,$@))

build/commands-%: tests/settings_commands/%.fsc $(wildcard tests/settings_commands/*.fsc tests/arch_routes/* tests/settings_access/*.fsc tests/integration/*.fsc tests/response/*.fsc src/settings/*.fsc src/session/*.fsc) $(SHARED_INPUTS) settings-commands.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
