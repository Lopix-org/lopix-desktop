# Session, the saved effects and the compositor.
include restart-policy.mk

SFX_STAGE = build/session-effects-stage
SFX_PROGRAMS = lopix-session lopix-session-short lopix-wm lopix-shell lopix-notifications

build/session-effects-unit: tests/session_effects/unit.fsc $(SHARED_INPUTS) session-effects.mk | build
	$(COMPILE) $< -o $@
build/session-effects-fake: tests/session_effects/fake.fsc session-effects.mk | build
	$(COMPILE) $< -o $@
build/session-effects-run: tests/session_effects/run.fsc $(SHARED_INPUTS) session-effects.mk | build
	$(COMPILE) $< -o $@

$(SFX_STAGE) $(SFX_STAGE)/missing:
	mkdir -p $@
$(addprefix $(SFX_STAGE)/,$(SFX_PROGRAMS) session-effects-run): $(SFX_STAGE)/%: build/% | $(SFX_STAGE)
	cp $< $@
$(SFX_STAGE)/lopix-composite: build/session-effects-fake | $(SFX_STAGE)
	cp $< $@
$(addprefix $(SFX_STAGE)/missing/,lopix-session lopix-wm lopix-shell lopix-notifications): $(SFX_STAGE)/missing/%: build/% | $(SFX_STAGE)/missing
	cp $< $@

# The second half is a real desktop with the real compositor, tests/live/effects.fsc.
.PHONY: effects-profile-test session-effects-test
effects-profile-test: build/session-effects-unit
	$(PRIVATE) timeout 20 /build/session-effects-unit

session-effects-test: private PRIVATE_EXTRA = --ro-bind "$(CURDIR)/$(SFX_STAGE)" /build --ro-bind "$(CURDIR)/$(SFX_STAGE)/missing" /missing \
	--perms 0700 --dir /tmp/run --setenv XDG_RUNTIME_DIR /tmp/run
session-effects-test: restart-policy-check $(addprefix $(SFX_STAGE)/,$(SFX_PROGRAMS) session-effects-run lopix-composite) $(addprefix $(SFX_STAGE)/missing/,lopix-session lopix-wm lopix-shell lopix-notifications)
	$(PRIVATE) timeout 120 dbus-run-session -- /build/session-effects-run
	$(MAKE) -f live-session.mk live-effects-test
