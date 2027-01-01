ifndef KEYRING_AGENT_MK_INCLUDED
KEYRING_AGENT_MK_INCLUDED := 1
# Included by the desktop Makefile. The registration test needs the private
# in-memory test fixture from the pinned keyring checkout.
KEYRING_FIXTURE ?= ../lopix-keyring/build/crypto4-fast/provider
NETWORK_AGENT_INPUTS = $(wildcard src/network_agent/*.fsc) $(SHARED_INPUTS) src/session/secret_input.fsc keyring-agent.mk
.PHONY: keyring-agent keyring-agent-test
keyring-agent: build/lopix-secret-agent
build/lopix-secret-agent: $(NETWORK_AGENT_INPUTS) | build
	$(COMPILE) src/network_agent/main.fsc -o $@
build/network-agent-test: tests/keyring_network/run.fsc tests/keyring_network/trials.fsc tests/integration/private_bus.fsc $(NETWORK_AGENT_INPUTS) | build
	$(COMPILE) -I tests $< -o $@
keyring-agent-test: build/lopix-secret-agent build/network-agent-test
	timeout 30 bwrap --die-with-parent --new-session --unshare-all --clearenv \
		--ro-bind /usr /usr --ro-bind /etc /etc --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib64 /lib64 \
		--tmpfs /usr/share/dbus-1/services --dev /dev --proc /proc --tmpfs /tmp \
		--perms 0700 --dir /tmp/home --perms 0700 --dir /tmp/run --setenv XDG_RUNTIME_DIR /tmp/run \
		--setenv HOME /tmp/home --setenv LANG C.UTF-8 --setenv PATH /usr/bin --setenv LOPIX_KEYRING_TEST 1 \
		--ro-bind "$(abspath $(KEYRING_FIXTURE))" /suite/provider \
		--ro-bind "$(abspath tests/keyring_network/bus.conf)" /suite/bus.conf \
		--ro-bind "$(abspath build/lopix-secret-agent)" /suite/agent \
		--ro-bind "$(abspath build/network-agent-test)" /suite/test \
		--chdir /tmp -- dbus-run-session -- /suite/test
endif
