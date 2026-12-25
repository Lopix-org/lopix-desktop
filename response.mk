include Makefile

# The speed runs come first and one after the other: nothing may run beside them.
# After them the rules for closing, which mostly wait for the 2 s a program has to answer.
RESPONSE_SPEED := response-speed-plain response-speed-composite
RESPONSE_PLAIN := $(addsuffix -plain,response-answers response-meanwhile response-others)
RESPONSE_COMPOSITE := $(RESPONSE_PLAIN:-plain=-composite)
RESPONSE_CASES := $(RESPONSE_SPEED) $(RESPONSE_PLAIN) $(RESPONSE_COMPOSITE)
.PHONY: response response-plain response-composite $(RESPONSE_CASES)
response: response-plain response-composite
response-plain: response-speed-plain $(RESPONSE_PLAIN)
response-composite: response-speed-composite $(RESPONSE_COMPOSITE)
response-speed-composite: | response-speed-plain
$(RESPONSE_PLAIN) $(RESPONSE_COMPOSITE): | $(RESPONSE_SPEED)
$(RESPONSE_CASES): private PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /gallery --perms 0700 --dir /tmp/runtime --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv QT_QPA_PLATFORM xcb --setenv LIBGL_ALWAYS_SOFTWARE 1 $(if $(findstring composite,$@),--ro-bind "$(abspath $(COMPOSITE))" /composite)
$(RESPONSE_CASES): build/response-test build/lopix-wm build/lopix-session build/lopix-shell
	mkdir -p build/$@
	$(PRIVATE) timeout 40 dbus-run-session -- /build/response-test $(word 2,$(subst -, ,$@))

build/response-test: tests/response/run.fsc $(wildcard tests/response/*.fsc) tests/workflows/driver.fsc $(wildcard tests/integration/*.fsc) response.mk $(SHARED_INPUTS) | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@
