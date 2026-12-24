include Makefile

.PHONY: window-title-test
build/window-title-test: tests/window_title/run.fsc $(wildcard tests/integration/*.fsc src/shell/*.fsc) $(WM) window-title.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
window-title-test: build/window-title-test
	$(PRIVATE) timeout 30 dbus-run-session -- /build/window-title-test
