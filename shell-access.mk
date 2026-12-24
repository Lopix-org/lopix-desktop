include Makefile

ACCESS_TARGETS = shell-access shell-access-composite
.PHONY: $(ACCESS_TARGETS)
shell-access-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
$(ACCESS_TARGETS): build/access-run build/access-observer build/lopix-shell build/lopix-wm
	$(PRIVATE) timeout 35 dbus-run-session -- /build/access-run
	$(PRIVATE) timeout 35 dbus-run-session -- /build/access-run v5

build/access-%: tests/access/%.fsc tests/access/reader.fsc shell-access.mk $(wildcard tests/integration/*.fsc) tests/response/close.fsc tests/workflows/driver.fsc $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
