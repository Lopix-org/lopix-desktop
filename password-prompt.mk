include Makefile

PROMPT_INPUTS = $(wildcard tests/password_prompt/*.fsc tests/lock_screen/*.fsc tests/session_launcher/wakeups.fsc src/session/*.fsc src/shell/*.fsc) $(SHARED_INPUTS) password-prompt.mk

build/lopix-polkit-agent: src/session/polkit_agent.fsc $(PROMPT_INPUTS) | build
	$(COMPILE) $< -o $@
build/lopix-locker: src/session/locker.fsc $(PROMPT_INPUTS) | build
	$(COMPILE) $< -o $@
build/prompt-helper: tests/polkit_agent/fake_helper.fsc $(SHARED_INPUTS) password-prompt.mk | build
	$(COMPILE) $< -o $@
build/lock-check: tests/lock_screen/check.fsc password-prompt.mk | build
	$(COMPILE) $< -o $@
build/prompt-waits: tests/password_prompt/waits.fsc password-prompt.mk | build
	$(COMPILE) $< -o $@
build/password-prompt-test: tests/password_prompt/run.fsc $(PROMPT_INPUTS) | build
	$(COMPILE) -I tests $< -o $@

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
