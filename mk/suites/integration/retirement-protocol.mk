include Makefile
include mk/suites/integration/retirement-trace.mk

.PHONY: retirement-protocol protocol-lopix protocol-xvfb
retirement-protocol: protocol-lopix protocol-xvfb

build/retirement-protocol: tests/gallery_retirement/protocol.fsc tests/integration/xlib.fsc tests/integration/process.fsc mk/suites/integration/retirement-protocol.mk | build
	$(COMPILE) -I tests --check $<
	$(BUILD_TEST)

protocol-lopix protocol-xvfb: PRIVATE_EXTRA = --bind "$$out" /capture --setenv LOPIX_ISOLATED 1
protocol-lopix protocol-xvfb: build/retirement-protocol
	@$(fresh); $(FICSHC) --version >"$$out/trace" 2>&1; echo '$@ $(FLAGS)' >>"$$out/trace"; \
	sha256sum "$(SERVER)" /usr/bin/Xvfb $< >>"$$out/trace" || exit 1; status=0; \
	$(PRIVATE) timeout -k 2 15 dbus-run-session -- /build/retirement-protocol $(patsubst protocol-%,%,$@) >>"$$out/trace" 2>"$$out/stderr" || status=$$?; \
	cat "$$out/trace"; cat "$$out/stderr" >&2; exit $$status

# xcompmgr against one plain Xlib client on each server, with no Lopix program
# running. A race, so its messages are explained and shown, not judged.
.PHONY: retirement-control control-lopix control-xvfb
retirement-control: control-lopix control-xvfb
control-lopix control-xvfb: PRIVATE_EXTRA = --bind "$$out" /capture --setenv LOPIX_ISOLATED 1 \
	--ro-bind "$(abspath $(XCOMPMGR))" /composite --setenv MANAGER_TRACE /capture/manager.trace
control-lopix control-xvfb: build/retirement-protocol build/manager-trace.so build/retirement-manager
	test -f "$(XCOMPMGR)" -a -x "$(XCOMPMGR)"
	@$(fresh); status=0; $(PRIVATE) timeout -k 2 60 dbus-run-session -- /build/retirement-protocol $(patsubst control-%,%,$@) manager >"$$out/trace" 2>"$$out/stderr" || status=$$?; \
	cat "$$out/trace"; grep '^error ' "$$out/stderr" >"$$out/manager.stderr"; \
	build/retirement-manager --explain "$$out/manager.stderr" "$$out/manager.trace"; exit $$status
