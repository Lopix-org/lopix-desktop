include Makefile

.PHONY: response response-plain response-composite
response: response-plain response-composite
response-plain response-composite: PRIVATE_EXTRA += --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv QT_QPA_PLATFORM xcb --setenv LIBGL_ALWAYS_SOFTWARE 1
response-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
response-plain response-composite: build/response-test build/lopix-wm
	$(PRIVATE) timeout 40 dbus-run-session -- /build/response-test $@

build/response-test: tests/response/run.fsc tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) response.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
