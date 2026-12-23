include Makefile
include retirement-trace.mk

.PHONY: retirement-protocol protocol-lopix protocol-xvfb
retirement-protocol: protocol-lopix protocol-xvfb

build/retirement-protocol: tests/gallery_retirement/protocol.fsc tests/integration/xlib.fsc tests/integration/process.fsc retirement-protocol.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

protocol-lopix protocol-xvfb: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /capture --setenv LOPIX_ISOLATED 1
protocol-lopix protocol-xvfb: build/retirement-protocol
	mkdir build/$@
	$(FICSHC) --version >build/$@/trace 2>&1
	echo '$@ $(FLAGS)' >>build/$@/trace
	sha256sum "$(SERVER)" /usr/bin/Xvfb $< >>build/$@/trace
	@status=0; $(PRIVATE) timeout -k 2 15 dbus-run-session -- /build/retirement-protocol $(patsubst protocol-%,%,$@) >>build/$@/trace 2>build/$@/stderr || status=$$?; \
	cat build/$@/trace; cat build/$@/stderr >&2; exit $$status

# xcompmgr against one plain Xlib client on each server, with no Lopix program
# running. A race, so its messages are explained and shown, not judged.
.PHONY: retirement-control control-lopix control-xvfb
retirement-control: control-lopix control-xvfb
control-lopix control-xvfb: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /capture --setenv LOPIX_ISOLATED 1 \
	--ro-bind "$(abspath $(XCOMPMGR))" /composite --setenv MANAGER_TRACE /capture/manager.trace
control-lopix control-xvfb: build/retirement-protocol build/manager-trace.so build/retirement-manager
	test -f "$(XCOMPMGR)" -a -x "$(XCOMPMGR)"
	mkdir build/$@
	@status=0; $(PRIVATE) timeout -k 2 60 dbus-run-session -- /build/retirement-protocol $(patsubst control-%,%,$@) manager >build/$@/trace 2>build/$@/stderr || status=$$?; \
	cat build/$@/trace; grep '^error ' build/$@/stderr >build/$@/manager.stderr; \
	build/retirement-manager --explain build/$@/manager.stderr build/$@/manager.trace; exit $$status
