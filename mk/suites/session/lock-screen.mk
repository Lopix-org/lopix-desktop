include Makefile

LOCK_SCREEN_INPUTS = $(wildcard tests/lock_screen/*.fsc) src/session/*.fsc $(SHARED_INPUTS) mk/suites/session/lock-screen.mk

$(call test-program,lock-screen-test,lock_screen/run,$(LOCK_SCREEN_INPUTS))
build/lock-logind: tests/lock_screen/logind.fsc $(SHARED_INPUTS) mk/suites/session/lock-screen.mk | build
	$(COMPILE) $< -o $@

LOCK_PARTS = pictures silver sizes frames screens crash resume held system above tries quiet power secrets voice picture words look days level spoken
.PHONY: lock-screen-test $(addprefix lock-screen-,$(LOCK_PARTS))
lock-screen-test: $(addprefix lock-screen-,$(LOCK_PARTS))
$(addprefix lock-screen-,$(LOCK_PARTS)): lock-screen-%: build/lopix-locker build/lock-screen-test build/lock-check build/lock-logind
	mkdir -p build/lock-screen
	$(PRIVATE) timeout 90 dbus-run-session -- sh -c 'DBUS_SYSTEM_BUS_ADDRESS=$$DBUS_SESSION_BUS_ADDRESS exec /build/lock-screen-test $*'
$(addprefix lock-screen-,$(LOCK_PARTS)): PRIVATE_EXTRA = --setenv LOCK_FIXTURE 1 --setenv LANG en_US.UTF-8 \
	--bind "$(CURDIR)/build/lock-screen" /gallery \
	$(LOCK_EXTRA) --ro-bind tests/lock_screen/etc/pam.d /etc/pam.d --ro-bind tests/lock_screen/etc/passwd /etc/passwd
# The search in memory needs what the locker denies to every other program.
lock-screen-secrets: LOCK_EXTRA = --cap-add CAP_SYS_PTRACE
