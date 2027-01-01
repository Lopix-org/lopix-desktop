# The session and power daemon embed VERSION through session/crash_files.
SESSION_SOURCES := $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/programs/session.mk
SESSION_INPUTS := src/session/main.fsc $(SESSION_SOURCES) VERSION src/settings/memory.fsc \
	src/settings/decoration_ctl.fsc src/settings/input_controller.fsc src/shell/panel_behavior_ctl.fsc \
	$(wildcard src/wm/*.fsc)
POWER_DAEMON_INPUTS := src/session/power_daemon.fsc $(SESSION_SOURCES) VERSION src/settings/memory.fsc
LOCKER_INPUTS := src/session/locker.fsc $(SESSION_SOURCES) src/shell/art.fsc src/shell/logo.fsc
PROMPT_SOURCES := $(SESSION_SOURCES) $(wildcard src/shell/*.fsc)
SAFE_INPUTS := src/session/safe_question.fsc $(SESSION_SOURCES)

build/lopix-session: $(SESSION_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-powerd: $(POWER_DAEMON_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-locker: $(LOCKER_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-polkit-agent: src/session/polkit_agent.fsc $(PROMPT_SOURCES) | build
	$(COMPILE) $< -o $@
build/lopix-keyring-prompt: src/session/keyring_prompt.fsc $(PROMPT_SOURCES) | build
	$(COMPILE) $< -o $@
build/lopix-session-launcher: src/session/launcher.fsc $(SESSION_SOURCES) VERSION src/settings/memory.fsc | build
	$(COMPILE) $< -o $@
build/lopix-safe: $(SAFE_INPUTS) | build
	$(COMPILE) $< -o $@
