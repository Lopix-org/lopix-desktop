# The classic editor. The shipped one has its own suites.
SETTINGS_HOST = legacy
include Makefile

CASES := $(foreach size,1024 1920,$(foreach theme,graphite silver,$(foreach mode,normal large scale,$(foreach layout,classic compact dual,qa-$(size)-$(theme)-$(mode)-$(layout)))))
.PHONY: personalization $(CASES)
personalization: $(CASES)
$(CASES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/personalization/$@" /gallery
$(CASES): all build/lopix-shell build/personalization-test
	mkdir -p build/personalization/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/personalization-test $(subst -, ,$(patsubst qa-%,%,$@)) >build/personalization/$@/actions.log; \
		status=$$?; cat build/personalization/$@/actions.log; exit $$status

build/personalization-test: tests/personalization/run.fsc $(wildcard tests/integration/*.fsc) personalization.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

GESTURES := gesture-restore gesture-switch gesture-edit gesture-replace gesture-painted gesture-held gesture-ahead gesture-rapid gesture-other gesture-unread
.PHONY: gestures $(GESTURES)
gestures: $(GESTURES)
$(GESTURES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
$(GESTURES): all build/lopix-shell build/personalization-test
	mkdir -p build/$@
	$(PRIVATE) timeout 30 dbus-run-session -- /build/personalization-test 1024 graphite gesture $@
