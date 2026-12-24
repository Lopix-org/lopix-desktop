include Makefile

LOCK_SCREEN_INPUTS = $(wildcard tests/lock_screen/*.fsc) src/session/*.fsc src/shared/popup_menu.fsc $(SHARED_INPUTS) lock-screen.mk

build/lopix-locker: src/session/locker.fsc $(LOCK_SCREEN_INPUTS) | build
	$(COMPILE) $< -o $@
build/lock-screen-test: tests/lock_screen/run.fsc $(LOCK_SCREEN_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
build/lock-check: tests/lock_screen/check.fsc lock-screen.mk | build
	$(COMPILE) $< -o $@
build/lock-logind: tests/lock_screen/logind.fsc $(SHARED_INPUTS) lock-screen.mk | build
	$(COMPILE) $< -o $@

LOCK_PARTS = pictures silver sizes frames screens crash resume above tries quiet power secrets voice picture words look days level spoken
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
