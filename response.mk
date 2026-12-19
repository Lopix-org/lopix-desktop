include Makefile

.PHONY: response response-plain response-composite
response: response-plain response-composite
response-plain response-composite: PRIVATE_EXTRA += --bind "$(CURDIR)/build/$@" /gallery --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv QT_QPA_PLATFORM xcb --setenv LIBGL_ALWAYS_SOFTWARE 1
response-composite: PRIVATE_EXTRA += --ro-bind "$(abspath $(COMPOSITE))" /composite
response-plain response-composite: build/response-test build/lopix-wm build/lopix-session build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 65 dbus-run-session -- /build/response-test $@

build/response-test: tests/response/run.fsc $(wildcard tests/response/*.fsc) tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) response.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
