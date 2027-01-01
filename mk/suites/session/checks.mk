include Makefile

# app-clipboard-dnd
.PHONY: app-clipboard-dnd-check app-clipboard-dnd-test
app-clipboard-dnd-check: $(LIB_INPUTS)
	$(COMPILE) --check tests/app_clipboard_dnd/manager.fsc

build/app-clipboard-host: tests/app_clipboard_dnd/manager.fsc src/session/clipboard.fsc $(SHARED_INPUTS) | build
	$(COMPILE) $< -o $@

app-clipboard-dnd-test: PRIVATE_EXTRA = --ro-bind "$(CURDIR)/tests/app_clipboard_dnd" /app-tests
app-clipboard-dnd-test: app-clipboard-dnd-check build/app-clipboard-host
	$(PRIVATE) timeout 120 python3 /app-tests/run_suite.py

# clipboard
.PHONY: clipboard-check clipboard-plain clipboard-composite clipboard-test

clipboard-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/clipboard/run.fsc
	$(COMPILE) --check src/session/clipboard.fsc

$(call test-program,clipboard-test,clipboard/run,src/session/clipboard.fsc mk/suites/session/checks.mk)

clipboard-plain: build/clipboard-test
	$(PRIVATE) timeout 60 /build/clipboard-test

clipboard-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
clipboard-composite: build/clipboard-test
	$(PRIVATE) timeout 60 /build/clipboard-test composite

clipboard-test: clipboard-plain clipboard-composite

# idle-preferences
build/idle-preferences-run: tests/idle_preferences/run.fsc src/shared/idle_preferences.fsc src/session/idle_preferences.fsc src/session/power_idle.fsc $(wildcard src/session/*.fsc) $(SHARED_INPUTS) mk/suites/session/checks.mk | build
	$(COMPILE) --check src/shared/idle_preferences.fsc
	$(COMPILE) --check src/session/idle_preferences.fsc
	$(COMPILE) --check tests/idle_preferences/run.fsc
	$(COMPILE) $< -o $@

.PHONY: idle-preferences-check idle-preferences-test
idle-preferences-check: $(LIB_INPUTS)
	$(COMPILE) --check src/shared/idle_preferences.fsc
	$(COMPILE) --check src/session/idle_preferences.fsc
	$(COMPILE) --check tests/idle_preferences/run.fsc

idle-preferences-test: idle-preferences-check build/lopix-session build/idle-preferences-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/idle-preferences-run

# idle-source
IDLE_SOURCE_INPUTS = src/session/idle_source.fsc src/session/power_idle.fsc tests/idle_source/run.fsc mk/suites/session/checks.mk $(SHARED_INPUTS)

$(call test-program,idle-source-run,idle_source/run,$(IDLE_SOURCE_INPUTS))

idle-source-plain idle-source-composite: PRIVATE_EXTRA = --setenv LOPIX_ISOLATED 1
idle-source-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite

.PHONY: idle-source-check idle-source-plain idle-source-composite idle-source-test
idle-source-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/idle_source.fsc
	$(COMPILE) -I tests --check tests/idle_source/run.fsc
idle-source-plain: idle-source-check build/idle-source-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/idle-source-run
idle-source-composite: idle-source-check build/idle-source-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/idle-source-run composite
idle-source-test: idle-source-plain idle-source-composite

# lifecycle-ctl
LFC_INPUTS = src/session/lifecycle_ctl.fsc src/session/lifecycle_check.fsc src/session/session_lifecycle.fsc src/session/lock_ctl.fsc src/session/lock_coordinator.fsc src/shared/power_inhibitors.fsc src/shared/power_actions.fsc tests/lifecycle_ctl/run.fsc tests/power_inhibitors/fixture.fsc tests/lock_ctl/mock_locker.fsc mk/suites/session/checks.mk $(SHARED_INPUTS)

.PHONY: lifecycle-ctl-check lifecycle-ctl-test
lifecycle-ctl-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/power_actions.fsc
	$(COMPILE) -I tests --check src/session/lifecycle_ctl.fsc
	$(COMPILE) -I tests --check tests/lifecycle_ctl/run.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
	$(COMPILE) -I tests --check tests/lock_ctl/mock_locker.fsc

$(call test-program,lifecycle-inhibitors-fixture,power_inhibitors/fixture,$(LFC_INPUTS))

build/lifecycle-mock-locker: tests/lock_ctl/mock_locker.fsc $(LFC_INPUTS) | build
	$(COMPILE) $< -o $@

$(call test-program,lifecycle-ctl-test,lifecycle_ctl/run,$(LFC_INPUTS))

lifecycle-ctl-test: build/power-bus.conf lifecycle-ctl-check build/lifecycle-inhibitors-fixture build/lifecycle-mock-locker build/lifecycle-ctl-test
	$(PRIVATE) timeout 60 dbus-run-session -- /build/lifecycle-ctl-test

# lock-ctl
LC_INPUTS = src/session/lock_ctl.fsc src/session/lock_coordinator.fsc tests/lock_ctl/mock_locker.fsc tests/lock_ctl/run.fsc mk/suites/session/checks.mk $(SHARED_INPUTS)

.PHONY: lock-ctl-check lock-ctl-test
lock-ctl-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/lock_ctl.fsc
	$(COMPILE) --check tests/lock_ctl/mock_locker.fsc
	$(COMPILE) --check tests/lock_ctl/run.fsc

build/lock-ctl-test: tests/lock_ctl/run.fsc $(LC_INPUTS) | build
	$(COMPILE) $< -o $@

lock-ctl-test: lock-ctl-check build/mock-locker build/lock-ctl-test
	$(PRIVATE) timeout 30 /build/lock-ctl-test

# password-prompt
PROMPT_INPUTS = $(wildcard tests/password_prompt/*.fsc tests/lock_screen/*.fsc tests/session_launcher/wakeups.fsc src/session/*.fsc src/shell/*.fsc) $(SHARED_INPUTS) mk/suites/session/checks.mk

build/prompt-helper: tests/polkit_agent/fake_helper.fsc $(SHARED_INPUTS) mk/suites/session/checks.mk | build
	$(COMPILE) $< -o $@
build/prompt-waits: tests/password_prompt/waits.fsc mk/suites/session/checks.mk | build
	$(COMPILE) $< -o $@
$(call test-program,password-prompt-test,password_prompt/run,$(PROMPT_INPUTS))

PROMPT_PARTS = pictures controls tries quiet monitors locked secrets voice words root faked rest
.PHONY: password-prompt-test $(addprefix password-prompt-,$(PROMPT_PARTS))
password-prompt-test: $(addprefix password-prompt-,$(PROMPT_PARTS))
$(addprefix password-prompt-,$(PROMPT_PARTS)): password-prompt-%: build/lopix-polkit-agent build/lopix-locker build/prompt-helper build/lock-check build/prompt-waits build/password-prompt-test
	mkdir -p build/password-prompt
	$(PRIVATE) timeout 90 dbus-run-session -- /build/password-prompt-test $*
$(addprefix password-prompt-,$(PROMPT_PARTS)): PRIVATE_EXTRA = --setenv LOCK_FIXTURE 1 --setenv LANG en_US.UTF-8 \
	--bind "$(CURDIR)/build/password-prompt" /gallery \
	$(PROMPT_EXTRA) --ro-bind tests/lock_screen/etc/pam.d /etc/pam.d --ro-bind tests/lock_screen/etc/passwd /etc/passwd
# The search in memory needs what the agent denies to every other program.
password-prompt-secrets: PROMPT_EXTRA = --cap-add CAP_SYS_PTRACE
# Names what pkexec runs only for a process with the rights of root.
password-prompt-root: PROMPT_EXTRA = --uid 0 --gid 0
# The dialog darkens the desktop when there is a compositor.
password-prompt-pictures: PROMPT_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite

# With a real Orca from ORCA_ROOT, as in reader.mk. Not part of the suite.
.PHONY: password-prompt-reader
password-prompt-reader: build/lopix-polkit-agent build/lopix-locker build/prompt-helper build/lock-check build/password-prompt-test
	test -x "$(ORCA_ROOT)/usr/bin/orca"
	mkdir -p build/password-prompt
	$(PRIVATE) timeout 90 dbus-run-session -- /build/password-prompt-test reader
password-prompt-reader: PRIVATE_EXTRA = --setenv LOCK_FIXTURE 1 --setenv LANG en_US.UTF-8 --ro-bind "$(ORCA_ROOT)" /reader \
	--setenv PATH /reader/usr/bin:/usr/bin --setenv LD_LIBRARY_PATH /reader/usr/lib \
	--setenv PYTHONPATH /reader/usr/lib/python3.14/site-packages \
	--setenv GI_TYPELIB_PATH /reader/usr/lib/girepository-1.0 --setenv GST_PLUGIN_SYSTEM_PATH_1_0 /none \
	--setenv XDG_DATA_DIRS /reader/usr/share:/usr/share --setenv GSETTINGS_BACKEND memory \
	--perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime \
	--ro-bind tests/lock_screen/etc/pam.d /etc/pam.d --ro-bind tests/lock_screen/etc/passwd /etc/passwd

# polkit-agent
POLKIT_DIR = tests/polkit_agent
POLKIT_INPUTS = $(wildcard $(POLKIT_DIR)/*.fsc) $(SHARED_INPUTS)

# Each part has its own server, bus and services, so they run side by side.
POLKIT_PARTS := polkit-agent-dialog polkit-agent-held polkit-agent-desktop polkit-agent-session polkit-agent-slots
.PHONY: polkit-agent-check polkit-agent-test polkit-agent-shots $(POLKIT_PARTS)
polkit-agent-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/polkit_agent.fsc
	$(COMPILE) -I tests --check $(POLKIT_DIR)/run.fsc
	$(COMPILE) --check $(POLKIT_DIR)/fake_helper.fsc
	$(COMPILE) --check $(POLKIT_DIR)/fake_logind.fsc
	$(COMPILE) --check $(POLKIT_DIR)/fake_polkitd.fsc

build/fake_helper: $(POLKIT_DIR)/fake_helper.fsc $(SHARED_INPUTS) mk/suites/session/checks.mk | build
	$(COMPILE) $< -o $@

build/fake_logind: $(POLKIT_DIR)/fake_logind.fsc $(SHARED_INPUTS) mk/suites/session/checks.mk | build
	$(COMPILE) $< -o $@

build/fake_polkitd: $(POLKIT_DIR)/fake_polkitd.fsc $(SHARED_INPUTS) mk/suites/session/checks.mk | build
	$(COMPILE) $< -o $@

build/polkit-agent-test: $(POLKIT_DIR)/run.fsc $(POLKIT_INPUTS) src/session/prompt_slot.fsc mk/suites/session/checks.mk | build
	$(BUILD_TEST)

build/polkit-agent-bus.conf: $(POLKIT_DIR)/bus.conf mk/suites/session/checks.mk | build
	cp $< $@

build/session-noagent/.ready: build/lopix-session build/lopix-wm build/lopix-shell | build
	mkdir -p build/session-noagent
	cp build/lopix-session build/lopix-wm build/lopix-shell build/session-noagent/
	touch $@

POLKIT_TEST_DEPS = build/polkit-agent-test build/polkit-agent-bus.conf build/fake_helper \
	build/fake_logind build/fake_polkitd build/lopix-polkit-agent build/lopix-locker \
	build/lopix-session build/lopix-wm build/lopix-shell build/lopix-screenshot build/session-noagent/.ready

POLKIT_PRIVATE_EXTRA = --bind "$(CURDIR)/build/polkit-shots" /out --ro-bind "$(CURDIR)/build/session-noagent" /session-noagent
polkit-agent-test: polkit-agent-check $(POLKIT_PARTS)
polkit-agent-slots: build/lopix-keyring-prompt
$(POLKIT_PARTS): PRIVATE_EXTRA = $(POLKIT_PRIVATE_EXTRA)
$(POLKIT_PARTS): $(POLKIT_TEST_DEPS)
	mkdir -p build/polkit-shots
	$(PRIVATE) timeout 90 /build/polkit-agent-test $(patsubst polkit-agent-%,%,$@)

polkit-agent-shots: PRIVATE_EXTRA = $(POLKIT_PRIVATE_EXTRA)
polkit-agent-shots: polkit-agent-check $(POLKIT_TEST_DEPS)
	mkdir -p build/polkit-shots
	rm -f build/polkit-shots/*.png
	$(PRIVATE) timeout 240 /build/polkit-agent-test shots

# power-coordinator
POWER_COORD_INPUTS = src/session/power_coordinator.fsc src/session/idle_source.fsc src/session/power_idle.fsc src/shared/idle_preferences.fsc src/shared/power_inhibitors.fsc src/shared/brightness.fsc src/shared/backlight.fsc tests/power_coordinator/run.fsc tests/power_inhibitors/fixture.fsc tests/backlight/mock.fsc tests/backlight/login.fsc tests/power_inhibitors/bus.conf mk/suites/session/checks.mk $(SHARED_INPUTS)

$(call test-program,power-coord-inhibitors,power_inhibitors/fixture,$(POWER_COORD_INPUTS))
$(call test-program,power-coord-backlight,backlight/mock,$(POWER_COORD_INPUTS))
$(call test-program,power-coord-run,power_coordinator/run,$(POWER_COORD_INPUTS))

.PHONY: power-coordinator-check power-coordinator-test
power-coordinator-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/power_coordinator.fsc
	$(COMPILE) -I tests --check tests/power_coordinator/run.fsc
power-coordinator-test: power-coordinator-check build/power-bus.conf build/power-coord-inhibitors build/power-coord-backlight build/power-coord-run
	$(PRIVATE) timeout 120 dbus-run-session -- /build/power-coord-run

# power-idle
POWER_IDLE_INPUTS = src/session/power_idle.fsc tests/power_idle/run.fsc tests/power_inhibitors/fixture.fsc mk/suites/session/checks.mk $(SHARED_INPUTS)

$(call test-program,power-idle-fixture,power_inhibitors/fixture,$(POWER_IDLE_INPUTS))
$(call test-program,power-idle-run,power_idle/run,$(POWER_IDLE_INPUTS))

.PHONY: power-idle-check power-idle-test
power-idle-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/power_idle.fsc
	$(COMPILE) -I tests --check tests/power_idle/run.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
power-idle-test: power-idle-check build/power-idle-fixture build/power-idle-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/power-idle-run

# power-inhibitors
POWER_INHIBITORS_INPUTS = src/shared/power_inhibitors.fsc tests/power_inhibitors/fixture.fsc tests/power_inhibitors/run.fsc mk/suites/session/checks.mk $(SHARED_INPUTS)

$(call test-program,power-inhibitors-fixture,power_inhibitors/fixture,$(POWER_INHIBITORS_INPUTS))
$(call test-program,power-inhibitors-run,power_inhibitors/run,$(POWER_INHIBITORS_INPUTS))

.PHONY: power-inhibitors-check power-inhibitors-test
power-inhibitors-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/shared/power_inhibitors.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/run.fsc
power-inhibitors-test: build/power-bus.conf power-inhibitors-check build/power-inhibitors-fixture build/power-inhibitors-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/power-inhibitors-run

# power-profiles
.PHONY: power-profiles-check power-profiles
power-profiles-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check tests/power_profiles/run.fsc
	$(COMPILE) -I tests --check tests/power_profiles/fixture.fsc

build/power-profiles-test: tests/power_profiles/run.fsc mk/suites/session/checks.mk $(SHARED_INPUTS) | build
	$(CHECKED_TEST)

power-profiles: power-profiles-check build/power-profiles-fixture build/power-profiles-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/power-profiles-test

# session-lifecycle
SESSION_LIFECYCLE_INPUTS = src/session/session_lifecycle.fsc tests/session_lifecycle/run.fsc tests/power_inhibitors/fixture.fsc mk/suites/session/checks.mk $(SHARED_INPUTS)

$(call test-program,session-lifecycle-fixture,power_inhibitors/fixture,$(SESSION_LIFECYCLE_INPUTS))
$(call test-program,session-lifecycle-run,session_lifecycle/run,$(SESSION_LIFECYCLE_INPUTS))

.PHONY: session-lifecycle-check session-lifecycle-test
session-lifecycle-check: $(LIB_INPUTS)
	$(COMPILE) -I tests --check src/session/session_lifecycle.fsc
	$(COMPILE) -I tests --check tests/session_lifecycle/run.fsc
	$(COMPILE) -I tests --check tests/power_inhibitors/fixture.fsc
session-lifecycle-test: session-lifecycle-check build/session-lifecycle-fixture build/session-lifecycle-run
	$(PRIVATE) timeout 60 dbus-run-session -- /build/session-lifecycle-run
