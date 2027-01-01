include Makefile

# Runs a virtual machine that belongs to the test, so it is in no suite.
VM ?=
PKG ?= build/pkg
export VM GUEST_PASSWORD
WALK_OUT ?= build/guest-walk

.PHONY: guest-walk guest-walk-check guest-setup guest-config
build/guest-walk-tool: tests/guest/walk.fsc mk/suites/session/guest-walk.mk Makefile | build
	$(COMPILE) $< -o $@

guest-walk-check:
	$(COMPILE) --check tests/guest/walk.fsc

guest-config:
	@test -x "$$VM/vm.sh" && test -n "$$VM" || { echo "Set VM to a disposable guest directory containing vm.sh"; exit 1; }
	@case "$$GUEST_PASSWORD" in ''|*[!a-z0-9]*) echo "Set GUEST_PASSWORD to a disposable test value using lowercase letters and digits"; exit 1;; esac

guest-setup: guest-config
	@sh tests/guest/setup.sh "$$VM" "$(PKG)/arch" "$$GUEST_PASSWORD"

guest-walk: build/guest-walk-tool guest-config
	mkdir -p $(WALK_OUT)
	@$< "$$VM" "$(abspath $(WALK_OUT))" "$$GUEST_PASSWORD"
