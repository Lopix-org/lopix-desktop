include Makefile

.PHONY: settings-results results-native results-composite
settings-results: results-native results-composite
build/settings-results: tests/settings_results/run.fsc src/settings/frame.fsc src/settings/results.fsc src/settings/navigation.fsc settings-results.mk $(SHARED_INPUTS) $(wildcard tests/integration/*.fsc) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

results-native results-composite: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --ro-bind "$(abspath $(COMPOSITE))" /composite --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime
results-native results-composite: build/settings-results build/lopix-wm
	mkdir -p build/$@
	$(PRIVATE) timeout 60 dbus-run-session -- /build/settings-results $@
