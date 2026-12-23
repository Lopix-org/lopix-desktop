include Makefile

.PHONY: retirement-protocol protocol-lopix protocol-xvfb
retirement-protocol: protocol-lopix protocol-xvfb

build/retirement-protocol: tests/gallery_retirement/protocol.fsc tests/integration/xlib.fsc tests/integration/process.fsc retirement-protocol.mk | build
	$(COMPILE) -I tests --check $<
	$(COMPILE) -I tests $< -o $@

protocol-lopix protocol-xvfb: PRIVATE_EXTRA = --bind "$(CURDIR)/build/$@" /capture --setenv LOPIX_ISOLATED 1
protocol-lopix protocol-xvfb: build/retirement-protocol
	rm -rf build/$@; mkdir -p build/$@
	$(FICSHC) --version >build/$@/trace 2>&1
	echo '$@ $(FLAGS)' >>build/$@/trace
	sha256sum "$(SERVER)" /usr/bin/Xvfb $< >>build/$@/trace
	@status=0; $(PRIVATE) timeout -k 2 15 dbus-run-session -- /build/retirement-protocol $(patsubst protocol-%,%,$@) >>build/$@/trace 2>build/$@/stderr || status=$$?; \
	cat build/$@/trace; cat build/$@/stderr >&2; exit $$status
