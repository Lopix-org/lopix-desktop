include Makefile

# Runs a virtual machine that belongs to the test, so it is in no suite.
VM ?= /var/tmp/lopix-arch-vm
PKG ?= build/pkg
SERVER_ARCHIVE ?= $(lastword $(sort $(wildcard ../lopix-server/build/lopix-server-*-linux-x86_64.tar.gz)))
GUEST_PASSWORD ?=
WALK_OUT ?= build/guest-walk

.PHONY: guest-walk guest-walk-check guest-setup
build/guest-walk-tool: tests/guest/walk.fsc guest-walk.mk Makefile | build
	$(COMPILE) $< -o $@

guest-walk-check:
	$(COMPILE) --check tests/guest/walk.fsc

guest-setup:
	sh tests/guest/setup.sh "$(VM)" "$(PKG)" "$(SERVER_ARCHIVE)" "$(GUEST_PASSWORD)"

guest-walk: build/guest-walk-tool
	mkdir -p $(WALK_OUT)
	$< "$(VM)" "$(abspath $(WALK_OUT))" "$(GUEST_PASSWORD)"
