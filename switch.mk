include Makefile

.PHONY: switch-test switch-plain switch-composite
switch-test: switch-plain switch-composite
switch-composite: PRIVATE_EXTRA = --ro-bind "$(abspath $(COMPOSITE))" /composite
switch-plain switch-composite: build/switch-test build/lopix-session build/lopix-wm build/lopix-shell
	$(PRIVATE) timeout 35 dbus-run-session -- /build/switch-test $@

build/switch-test: tests/switch/run.fsc tests/shortcuts/product.fsc switch.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests/shortcuts --check $<
	$(COMPILE) -I tests/shortcuts $< -o $@
