# The classic editor. The shipped one has its own suites.
SETTINGS_HOST = legacy
include Makefile
include tests/settings_display_parity/access.mk

DISPLAY_TESTS = display-saved display-saved-composite display-saved-scaled
.PHONY: $(DISPLAY_TESTS)
display-saved-scaled: DISPLAY_ARGS = scaled
display-saved-composite: DISPLAY_CM = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(DISPLAY_TESTS): PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery $(DISPLAY_CM)
$(DISPLAY_TESTS): build/display-saved-test build/lopix-session build/lopix-wm build/lopix-shell build/lopix-settings
	mkdir -p build/$@
	$(PRIVATE) timeout 45 dbus-run-session -- /build/display-saved-test $(DISPLAY_ARGS)

build/display-saved-test: tests/display_saved/run.fsc $(wildcard src/settings/*.fsc) display-saved.mk tests/response/close.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) $(SHARED_INPUTS) | build
	$(DISPLAY_COMPILE) --check $<
	$(DISPLAY_COMPILE) $< -o $@
build/display-saved-test: $(DISPLAY_INPUTS)
