include Makefile

.PHONY: wm-ewmh-check wm-ewmh-test
build/wm-ewmh-test: tests/wm_ewmh/run.fsc $(wildcard tests/wm_ewmh/*.fsc tests/integration/*.fsc) wm-ewmh.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

wm-ewmh-check: build/wm-ewmh-test
wm-ewmh-test: build/wm-ewmh-test build/lopix-wm
	$(PRIVATE) timeout 40 dbus-run-session -- /build/wm-ewmh-test
