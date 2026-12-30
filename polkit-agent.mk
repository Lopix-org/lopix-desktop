include Makefile

POLKIT_DIR = tests/polkit_agent
POLKIT_INPUTS = $(wildcard $(POLKIT_DIR)/*.fsc) $(SHARED_INPUTS)
POLKIT_AGENT_INPUTS = $(wildcard src/session/*.fsc src/shell/*.fsc) $(POLKIT_INPUTS) polkit-agent.mk
LOCKER_INPUTS = src/session/locker.fsc src/session/*.fsc $(SHARED_INPUTS) ses05.mk

# Each part has its own server, bus and services, so they run side by side.
POLKIT_PARTS := polkit-agent-dialog polkit-agent-held polkit-agent-desktop polkit-agent-session polkit-agent-slots
.PHONY: polkit-agent-check polkit-agent-test polkit-agent-shots $(POLKIT_PARTS)
polkit-agent-check: $(LIB_INPUTS)
	$(COMPILE) --check src/session/polkit_agent.fsc
	$(COMPILE) -I tests --check $(POLKIT_DIR)/run.fsc
	$(COMPILE) --check $(POLKIT_DIR)/fake_helper.fsc
	$(COMPILE) --check $(POLKIT_DIR)/fake_logind.fsc
	$(COMPILE) --check $(POLKIT_DIR)/fake_polkitd.fsc

build/lopix-polkit-agent: src/session/polkit_agent.fsc $(POLKIT_AGENT_INPUTS) | build
	$(COMPILE) $< -o $@

build/lopix-locker: src/session/locker.fsc $(LOCKER_INPUTS) | build
	$(COMPILE) $< -o $@

build/lopix-screenshot: src/shell/screenshot_tool.fsc src/shared/screenshot.fsc $(SHARED_INPUTS) polkit-agent.mk | build
	$(COMPILE) src/shell/screenshot_tool.fsc -o $@

build/fake_helper: $(POLKIT_DIR)/fake_helper.fsc $(SHARED_INPUTS) polkit-agent.mk | build
	$(COMPILE) $< -o $@

build/fake_logind: $(POLKIT_DIR)/fake_logind.fsc $(SHARED_INPUTS) polkit-agent.mk | build
	$(COMPILE) $< -o $@

build/fake_polkitd: $(POLKIT_DIR)/fake_polkitd.fsc $(SHARED_INPUTS) polkit-agent.mk | build
	$(COMPILE) $< -o $@

build/polkit-agent-test: $(POLKIT_DIR)/run.fsc $(POLKIT_INPUTS) src/session/prompt_slot.fsc polkit-agent.mk | build
	$(COMPILE) -I tests $< -o $@

build/polkit-agent-bus.conf: $(POLKIT_DIR)/bus.conf polkit-agent.mk | build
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
