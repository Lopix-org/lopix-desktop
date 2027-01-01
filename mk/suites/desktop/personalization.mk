include Makefile

build/personalization-test: tests/personalization/run.fsc $(wildcard tests/integration/*.fsc) mk/suites/desktop/personalization.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

GESTURES := gesture-restore gesture-edit gesture-replace gesture-painted gesture-held gesture-ahead gesture-rapid gesture-other gesture-unread
.PHONY: gestures $(GESTURES)
gestures: $(GESTURES)
$(GESTURES): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery
$(GESTURES): all build/lopix-shell build/personalization-test
	mkdir -p build/$@
	$(PRIVATE) timeout 30 dbus-run-session -- /build/personalization-test $@
